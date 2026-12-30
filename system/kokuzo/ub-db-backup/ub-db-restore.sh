# Copies a backup back to an SSD pool. Never touches the live database:
# it only makes a new dataset. README.md has the steps for switching over to it.
#
# Usage: ub-db-restore <new dataset, e.g. apps/vecdb-restored> [backup snapshot]
set -euo pipefail
DST=${DST:-tank/ub-db-backup/vecdb}
TO=${1:?usage: ub-db-restore <new dataset> [snapshot]}
SNAP=${2:-$(zfs list -H -o name -t snapshot -S createtxg -d1 "$DST" | grep -F "@ubbak_" | head -1)}
exec 9>"${LOCK:-/run/ub-db-backup.lock}"
flock -n 9 || { echo "a backup or test is running"; exit 1; }
if zfs list -H "$TO" >/dev/null 2>&1; then echo "$TO already exists"; exit 1; fi
echo "restoring $SNAP to $TO"
zfs send -L -e "$SNAP" 9>&- | pv -f -i 60 -b -t -r 9>&- | zfs receive -u -o recordsize=8K -o compression=lz4 -o atime=off \
  -o xattr=sa -o acltype=posix -o logbias=throughput -o redundant_metadata=most -o canmount=on \
  -o readonly=off -o primarycache=all -o mountpoint="/srv/${TO##*/}" "$TO" 9>&-
[ "$(zfs get -Hp -o value guid "$TO@${SNAP#*@}")" = "$(zfs get -Hp -o value guid "$SNAP")" ] || { echo "copy does not match"; exit 1; }
# Lets the nightly backup carry on from here once $TO takes the live one's name.
zfs bookmark "$TO@${SNAP#*@}" "$TO#${SNAP#*@}"
zfs destroy "$TO@${SNAP#*@}"
echo "done: $TO is ready, not mounted. Next steps are in the README."
