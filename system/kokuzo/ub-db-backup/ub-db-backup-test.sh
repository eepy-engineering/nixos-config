# Proves the newest backup can be started: clones it, starts a throwaway Postgres on the
# clone without any network, lets it recover as after a power cut, checks that every
# database opens and that a random set of tables and indexes is intact. Prints object
# counts and names of damaged relations only, never row contents. Runs as root.
set -euo pipefail

DST=${DST:-tank/ub-db-backup/vecdb}
CLONE=${CLONE:-tank/ub-db-backup/vecdb-test}
MNT=${MNT:-/run/ub-db-test}
IMAGE=${IMAGE:-kokuzo.tailc38f.ts.net/cnpg-timescaledb:17.11-ts2.31.0-bookworm}
CHECK_S=${CHECK_S:-1800}               # how long to spend checking tables and indexes
MAX_REL=${MAX_REL:-8589934592}         # skip relations bigger than this (8 GiB)
MAX_AGE_H=${MAX_AGE_H:-30}             # complain if the newest backup is older than this
START_S=${START_S:-14400}              # how long recovery may take
STATE=${STATE:-/var/lib/ub-db-backup}
LOCK=${LOCK:-/run/ub-db-backup.lock}
RUNNER=${RUNNER:-ctr}                  # ctr = k3s' containerd; native = local binaries (for tests)
PGBIN=${PGBIN:-}
CID=ub-db-test
# recovery_prefetch and the two after it: tank is hard drives, replaying one block at a time takes half a day.
PGARGS=(-c port=5432 -c listen_addresses= -c unix_socket_directories=/tmp -c unix_socket_permissions=0700
  -c ssl=off -c archive_mode=off -c logging_collector=off -c log_destination=stderr
  -c autovacuum=off -c shared_buffers=2GB -c max_connections=100 -c huge_pages=off
  -c recovery_prefetch=on -c maintenance_io_concurrency=1000 -c wal_decode_buffer_size=256MB
  -c dynamic_shared_memory_type=mmap -c max_parallel_workers_per_gather=0
  -c hba_file=/tmp/hba.conf -c ident_file=/dev/null
  -c timescaledb.max_background_workers=0 -c log_statement=none -c log_min_messages=warning
  -c log_min_error_statement=panic)

mkdir -p "$STATE" "$MNT"
OUT=$STATE/test.log
: >"$OUT"
log() { echo "$(date -u +%FT%TZ) $*" | tee -a "$OUT"; }
status() {
  jq -n --arg s "$1" --arg m "$2" --arg t "$(date -u +%FT%TZ)" --arg snap "${SNAP:-}" --argjson took "$SECONDS" \
    '{state:$s,message:$m,time:$t,snapshot:$snap,seconds:$took}' >"$STATE/test.json.tmp"
  mv "$STATE/test.json.tmp" "$STATE/test.json"
}

exec 9>"$LOCK"
flock -w "${LOCK_WAIT:-21600}" 9 || { log "a backup is still running"; exit 1; }

# How to start the server and run psql, in a container or natively.
UIDPG=26
server() {
  if [ "$RUNNER" = ctr ]; then
    # No --net-host and no --cni: the container only has a loopback device.
    k3s ctr -n k8s.io run --rm --user "$UIDPG:$UIDPG" --memory-limit 6442450944 \
      --mount "type=bind,src=$MNT,dst=/data,options=rbind:rw" "$IMAGE" "$CID" \
      sh -c 'umask 077; echo "local all all trust" >/tmp/hba.conf; exec postgres -D /data/pgdata "$@"' sh "${PGARGS[@]}"
  else
    echo "local all all trust" >/tmp/hba.conf
    chown "$UIDPG" /tmp/hba.conf
    setpriv --reuid "$UIDPG" --regid "$UIDPG" --clear-groups "$PGBIN/postgres" -D "$MNT/pgdata" "${PGARGS[@]}"
  fi
}
sql() { # sql <db> <query>
  if [ "$RUNNER" = ctr ]; then
    k3s ctr -n k8s.io task exec --exec-id "q$RANDOM$RANDOM" --user "$UIDPG:$UIDPG" "$CID" \
      psql -h /tmp -U postgres -d "$1" -XAtq -v ON_ERROR_STOP=1 -c "$2" </dev/null
  else
    psql -h /tmp -U postgres -d "$1" -XAtq -v ON_ERROR_STOP=1 -c "$2" </dev/null
  fi
}
stop() {
  if [ "$RUNNER" = ctr ]; then
    k3s ctr -n k8s.io task kill -s SIGINT "$CID" 2>/dev/null || true
  else
    pkill -INT -o -f "postgres -D $MNT/pgdata" 2>/dev/null || true
  fi
}

SRV=
finish() {
  rc=$?
  trap - EXIT
  set +e       # clean up to the end, whatever fails
  if [ -n "$SRV" ]; then
    stop
    for _ in $(seq 60); do kill -0 "$SRV" 2>/dev/null || break; sleep 1; done
    [ "$RUNNER" = ctr ] && { k3s ctr -n k8s.io task kill -s SIGKILL "$CID"; sleep 2; k3s ctr -n k8s.io container rm "$CID"; } >/dev/null 2>&1
  fi
  for _ in 1 2 3 4 5; do
    zfs list -H "$CLONE" >/dev/null 2>&1 || break
    zfs destroy -r "$CLONE" && break
    sleep 5
  done
  if [ "$rc" != 0 ]; then
    log "TEST FAILED (exit $rc)"
    status failed "restore test failed, see $OUT"
  fi
  exit "$rc"
}
trap finish EXIT
status running "testing"

zfs list -H "$CLONE" >/dev/null 2>&1 && zfs destroy -r "$CLONE"     # left by a crash
SNAP=$(zfs list -H -o name -t snapshot -S createtxg -d1 "$DST" | grep -F "@ubbak_" | head -1)
age_h=$((($(date +%s) - $(zfs get -Hp -o value creation "$SNAP")) / 3600))
log "newest backup: $SNAP, $age_h h old"
STALE=0
[ "$age_h" -le "$MAX_AGE_H" ] || { STALE=1; log "that is too old, the nightly run is not working"; }

zfs clone -o readonly=off -o mountpoint="$MNT" -o canmount=on -o recordsize=8K -o compression=lz4 \
  -o sync=disabled -o atime=off "$SNAP" "$CLONE"
UIDPG=$(stat -c %u "$MNT/pgdata")
rm -f "$MNT/pgdata/postmaster.pid" "$MNT/pgdata/postmaster.opts"

log "starting Postgres on a copy (no network)"
server >>"$OUT" 2>&1 9>&- &
SRV=$!
t0=$SECONDS
until sql postgres "select 1" >/dev/null 2>&1; do
  kill -0 "$SRV" 2>/dev/null || { log "Postgres stopped while recovering"; exit 1; }
  [ $((SECONDS - t0)) -lt "$START_S" ] || { log "recovery took too long"; exit 1; }
  sleep 10
done
log "recovered and open after $((SECONDS - t0)) s; checkpoint $(sql postgres "select checkpoint_time from pg_control_checkpoint()")"

mapfile -t DBS < <(sql postgres "select datname from pg_database where datallowconn and datname <> 'template0' order by pg_database_size(oid) desc")
bad=0 checked=0 bytes=0
for db in "${DBS[@]}"; do
  n=$(sql "$db" "select count(*) from pg_class") || { log "database $db does not open"; bad=$((bad + 1)); continue; }
  log "database $db opens ($n relations)"
  sql "$db" "create extension if not exists amcheck" >/dev/null 2>>"$OUT" || { log "no amcheck in $db"; bad=$((bad + 1)); }
done

# Random tables and B-tree indexes, biggest database first, until the time is up.
c0=$SECONDS
for db in "${DBS[@]}"; do
  [ $((SECONDS - c0)) -lt "$CHECK_S" ] || break
  while IFS='|' read -r oid kind size name; do
    [ $((SECONDS - c0)) -lt "$CHECK_S" ] || break
    if [ "$kind" = i ]; then
      q="select count(*) from (select bt_index_check($oid::regclass, false)) x"
      want=1
    else
      # Counts problems; the messages can quote row data, so they are never printed.
      q="select count(*) from verify_heapam($oid::regclass, check_toast => false)"
      want=0
    fi
    got=$(sql "$db" "$q" 2>/dev/null) || got=error
    checked=$((checked + 1)) bytes=$((bytes + size))
    if [ "$got" != "$want" ]; then
      bad=$((bad + 1))
      log "DAMAGED: $db $name (kind $kind, result $got)"
    fi
  done < <(sql "$db" "select c.oid, case when c.relkind='i' then 'i' else 'r' end, pg_relation_size(c.oid), c.oid::regclass
      from pg_class c left join pg_am a on a.oid=c.relam left join pg_index i on i.indexrelid=c.oid
      where pg_relation_size(c.oid) between 1 and $MAX_REL and c.relpersistence='p'
        and ((c.relkind='i' and a.amname='btree' and i.indisvalid) or (c.relkind in ('r','m') and a.amname='heap'))
      order by random()")
done
log "checked $checked tables and indexes, $((bytes / 1000000)) MB, in $((SECONDS - c0)) s; problems: $bad"

if grep -qE "PANIC|invalid page|could not read block" "$OUT"; then
  log "Postgres logged page or read errors"
  bad=$((bad + 1))
fi
[ "$bad" = 0 ] && [ "$STALE" = 0 ] || exit 1
log "the backup is good (${SECONDS} s)"
status ok "backup starts and passes the checks"
