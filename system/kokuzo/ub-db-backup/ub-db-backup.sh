# Nightly copy of the ub database's ZFS dataset to another pool. Runs as root.
#
# snapshot SRC -> send what changed since the last bookmark -> receive into DST
# -> check -> turn the snapshot into a bookmark (which holds no space) -> prune.
#
# Usage: ub-db-backup [--first]     --first allows the initial full copy.
set -euo pipefail

SRC=${SRC:-apps/vecdb8k}
DST=${DST:-tank/ub-db-backup/vecdb}
KEEP=${KEEP:-2}                                  # nights kept on DST
RATE=${RATE:-200m}                               # cap, bytes/s before compression (pv -L)
MIN_SRC_FREE=${MIN_SRC_FREE:-107374182400}       # stop if SRC has less room than this (100 GiB)
MIN_DST_FREE=${MIN_DST_FREE:-1099511627776}      # don't start if DST has less room than this (1 TiB)
WATCH_S=${WATCH_S:-20}
STATE=${STATE:-/var/lib/ub-db-backup}
LOCK=${LOCK:-/run/ub-db-backup.lock}
PREFIX=ubbak_

FIRST=0
[ "${1:-}" = --first ] && FIRST=1

mkdir -p "$STATE"
log() { echo "$(date -u +%FT%TZ) $*"; }
prop() { zfs get -Hp -o value "$1" "$2"; }
have() { zfs list -H -o name "$1" >/dev/null 2>&1; }
status() { # status <ok|failed|running> <message>
  jq -n --arg s "$1" --arg m "$2" --arg t "$(date -u +%FT%TZ)" --arg snap "${NAME:-}" \
    --argjson took "$((SECONDS))" --argjson bytes "${BYTES:-0}" \
    '{state:$s,message:$m,time:$t,snapshot:$snap,seconds:$took,sent_bytes:$bytes}' >"$STATE/backup.json.tmp"
  mv "$STATE/backup.json.tmp" "$STATE/backup.json"
}

exec 9>"$LOCK"
flock -w "${LOCK_WAIT:-7200}" 9 || { log "another backup or test is still running"; exit 1; }

NAME=$PREFIX$(date -u +%Y%m%dT%H%M%SZ)
SNAP=$SRC@$NAME
MARK=$SRC#$NAME
WATCHER=

finish() {
  rc=$?
  trap - EXIT
  set +e       # clean up to the end, whatever fails
  [ -n "$WATCHER" ] && kill "$WATCHER" 2>/dev/null
  # Never leave a snapshot behind on SRC: it would hold every block the database replaces.
  if have "$SNAP"; then
    if have "$DST@$NAME" && [ "$(prop guid "$SNAP")" = "$(prop guid "$DST@$NAME")" ] && ! have "$MARK"; then
      zfs bookmark "$SNAP" "$MARK" || true
    fi
    zfs destroy "$SNAP" || log "could not remove $SNAP, remove it by hand"
  fi
  if [ "$rc" != 0 ]; then
    log "FAILED (exit $rc)"
    status failed "backup failed, see journalctl -u ub-db-backup"
  fi
  exit "$rc"
}
trap finish EXIT

# Snapshots of ours that a crash or power cut left on SRC.
for s in $(zfs list -H -o name -t snapshot -d1 "$SRC" | grep -F "@$PREFIX" || true); do
  log "removing leftover $s"
  zfs destroy "$s"
done

# Newest of our snapshots on DST that SRC still has a bookmark for.
BASE=
if have "$DST"; then
  while read -r guid _; do
    m=$(zfs list -Hp -t bookmark -o guid,name -d1 "$SRC" | awk -v g="$guid" '$1==g{print $2; exit}')
    if [ -n "$m" ]; then BASE=$m; fi
  done < <(zfs list -Hp -t snapshot -o guid,name -s createtxg -d1 "$DST" | grep -F "@$PREFIX" || true)
  if [ -z "$BASE" ]; then
    log "$DST exists, but no snapshot on it matches a bookmark on $SRC. Not touching it: a new full copy needs a person."
    exit 1
  fi
elif [ "$FIRST" != 1 ]; then
  log "$DST does not exist. Run with --first for the first full copy."
  exit 1
fi

[ "$(prop available "$SRC")" -ge "$MIN_SRC_FREE" ] || { log "too little room on $SRC"; exit 1; }
PARENT=${DST%/*}
have "$PARENT" || zfs create -o mountpoint=none -o compression=zstd "$PARENT"
[ "$(prop available "$PARENT")" -ge "$MIN_DST_FREE" ] || { log "too little room on $PARENT"; exit 1; }

status running "copying"
zfs snapshot "$SNAP"
log "snapshot $SNAP, base ${BASE:-none (full copy)}"

# If SRC runs short of room while the snapshot exists, give up: the database matters more.
MAIN=$$
(
  exec 9>&-
  while sleep "$WATCH_S"; do
    if [ "$(prop available "$SRC")" -lt "$MIN_SRC_FREE" ]; then
      echo "$SRC is running short of room, stopping the copy"
      pkill -TERM -P "$MAIN" -x pv || true
    fi
  done
) &
WATCHER=$!

# Not compressed in the pipe: DST stores it with its own (stronger) compression.
RECV=(zfs receive -u)
if [ -n "$BASE" ]; then
  # -F also drops the hourly snapshots sanoid took of DST since the base.
  RECV+=(-F)
  zfs send -L -e -i "$BASE" "$SNAP" 9>&- | pv -f -i 60 -b -t -r -L "$RATE" 9>&- | "${RECV[@]}" "$DST" 9>&-
else
  RECV+=(-o mountpoint=none -o readonly=on -o compression=zstd -o recordsize=8K -o atime=off
    -o primarycache=metadata -o secondarycache=none -o redundant_metadata=most -o logbias=throughput)
  zfs send -L -e "$SNAP" 9>&- | pv -f -i 60 -b -t -r -L "$RATE" 9>&- | "${RECV[@]}" "$DST" 9>&-
fi
kill "$WATCHER" 2>/dev/null || true
WATCHER=

[ "$(prop guid "$SNAP")" = "$(prop guid "$DST@$NAME")" ] || { log "the copy on $DST does not match"; exit 1; }
if [ -n "$BASE" ]; then BYTES=$(prop written "$DST@$NAME"); else BYTES=$(prop referenced "$DST@$NAME"); fi
zfs bookmark "$SNAP" "$MARK"
zfs destroy "$SNAP"

# Keep the newest $KEEP of ours on DST; nothing else belongs there (sanoid's are redundant).
mapfile -t OURS < <(zfs list -H -o name -t snapshot -S createtxg -d1 "$DST" | grep -F "@$PREFIX")
for s in "${OURS[@]:$KEEP}"; do
  log "dropping old $s"
  zfs destroy "$s" || log "could not drop $s (in use?), trying again next time"
done
for s in $(zfs list -H -o name -t snapshot -d1 "$DST" | grep -vF "@$PREFIX" || true); do
  zfs destroy "$s" || true
done
# Bookmarks that no longer match a kept night.
KEPT=$(zfs list -Hp -t snapshot -o guid -d1 "$DST")
while read -r guid mark; do
  grep -qx "$guid" <<<"$KEPT" || zfs destroy "$mark"
done < <(zfs list -Hp -t bookmark -o guid,name -d1 "$SRC" | grep -F "#$PREFIX" || true)

log "done in ${SECONDS}s: $DST@$NAME, ${BYTES} bytes on $DST"
status ok "copied"
