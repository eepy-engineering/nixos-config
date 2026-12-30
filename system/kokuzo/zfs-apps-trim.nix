# kokuzo: nightly TRIM of the apps pool (ub database) + ZFS read-queue limits.
{ config, ... }:
{
  # ZFS read-queue limits, raised live on Dec 26 (async 3 -> 16, sync 10 -> 24).
  # This keeps them after a reboot; the live values are already set.
  # Kernel command line rather than boot.extraModprobeConfig: that one changes the
  # initrd, and a new initrd (84 MB) no longer fits on /boot (487 MB, ~36 MB free).
  boot.kernelParams = [
    "zfs.zfs_vdev_async_read_max_active=16"
    "zfs.zfs_vdev_sync_read_max_active=24"
  ];

  # Nightly TRIM of the apps pool only (Samsung 870 EVO, autotrim off).
  # The built-in weekly trim of all pools (services.zfs.trim) stays as it is.
  systemd.services.zpool-trim-apps = {
    description = "Nightly TRIM of the apps pool";
    after = [ "zfs-import.target" ];
    path = [ config.boot.zfs.package ];
    serviceConfig.Type = "oneshot";
    script = ''
      # If last night's trim is still running (or stuck), skip tonight.
      # ZFS would refuse a second trim anyway (EBUSY); this just logs it.
      if zpool status -t apps | grep -q "trimmed, started"; then
        echo "apps trim still running, skipping tonight"
        exit 0
      fi
      zpool trim apps   # resumes a paused trim, or starts a fresh full one
    '';
    startAt = "*-*-* 03:00:00 America/New_York"; # use "weekly" for once a week
  };
}
