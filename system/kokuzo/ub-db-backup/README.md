# Nightly backup of the ub database

Every night at 01:00 New York, `ub-db-backup` snapshots `apps/vecdb8k`, sends what changed since
the last night to `tank/ub-db-backup/vecdb`, and deletes the snapshot. Two nights are kept there as
`@ubbak_<UTC time>`. A bookmark on apps marks the last copied state and holds no space. Data and WAL
are in the same dataset, so a snapshot is what Postgres would find after a power cut.

Mondays at 04:00, `ub-db-backup-test` starts a throwaway Postgres on a clone of the newest backup
(k3s' containerd, no network), waits for recovery, opens every database and checks random tables and
indexes for damage. It prints counts and relation names only.

- State: `/var/lib/ub-db-backup/backup.json` and `test.json`. Logs: `journalctl -u ub-db-backup`.
- Failures go to the ZFS Discord webhook.
- Run now: `systemctl start --no-block ub-db-backup` or `ub-db-backup-test`.
- Off: `systemctl stop ub-db-backup.timer ub-db-backup-test.timer`, for good: drop the import of
  `ub-db-backup.nix`. Delete the copies: `zfs destroy -r tank/ub-db-backup`.
- sanoid snapshots tank as a whole and can't skip a dataset. Its snapshots of the copy are dropped by
  the next night's receive, so they don't pile up.
- "no snapshot on it matches a bookmark": the chain is broken. Rename the old copy
  (`zfs rename tank/ub-db-backup/vecdb tank/ub-db-backup/vecdb-old`), run `ub-db-backup --first`,
  and destroy the old copy once the new one is there.

## Restoring

1. Copy a night back to an SSD pool (a new dataset, the live one isn't touched):
   `ub-db-restore apps/vecdb-restored` (or add a snapshot name from
   `zfs list -t snapshot -d1 tank/ub-db-backup/vecdb`).
2. Stop Postgres and wait until the pod is gone:
   `kubectl annotate cluster.postgresql.cnpg.io vecdb -n vecdb --overwrite cnpg.io/hibernation=on`
3. Swap the datasets. The names matter: the nightly backup carries on from the restored one.
   ```
   zfs set mountpoint=/srv/vecdb-broken apps/vecdb8k     # if the live one still exists
   zfs rename apps/vecdb8k apps/vecdb-broken
   zfs rename apps/vecdb-restored apps/vecdb8k
   zfs set mountpoint=/srv/vecdb apps/vecdb8k && zfs mount apps/vecdb8k
   rm -f /srv/vecdb/pgdata/postmaster.pid
   ```
4. Start Postgres: the same annotate command with `hibernation=off`. It replays its log and opens.

On a new pool, use that pool's name and change `SRC` in `ub-db-backup.nix`.

Everything ub wrote after the backup is gone. Collectors believe they already sent it, so that
stretch has to be collected again, and ub-search has to rebuild its index.
