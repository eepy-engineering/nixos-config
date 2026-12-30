# kokuzo: nightly backup of the ub database (apps/vecdb8k) to tank, keeping 2 nights,
# plus a weekly restore test.
# How it works, how to restore, how to turn it off: ./ub-db-backup/README.md
{ config, pkgs, ... }:
let
  tool = name: extra: pkgs.writeShellApplication {
    inherit name;
    runtimeInputs = [ config.boot.zfs.package ]
      ++ (with pkgs; [ coreutils gnugrep gawk jq procps pv util-linux ]) ++ extra;
    text = builtins.readFile (./ub-db-backup + "/${name}.sh");
  };
  backup = tool "ub-db-backup" [ ];
  test = tool "ub-db-backup-test" [ config.services.k3s.package ];
  restore = tool "ub-db-restore" [ ];
in
{
  environment.systemPackages = [ backup test restore ];

  systemd.services.ub-db-backup = {
    description = "Copy the ub database to tank";
    after = [ "zfs-import.target" ];
    onFailure = [ "ub-db-backup-alert@%N.service" ];
    environment = {
      SRC = "apps/vecdb8k";
      KEEP = "2"; # nights
      RATE = "200m"; # bytes/s before compression
    };
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${backup}/bin/ub-db-backup";
      TimeoutStartSec = "12h";
    };
    # Before the nightly trim at 03:00, so the trim also cleans up after the copy.
    startAt = "*-*-* 01:00:00 America/New_York";
  };

  systemd.services.ub-db-backup-test = {
    description = "Start the newest ub database backup and check it";
    after = [ "zfs-import.target" "k3s.service" ];
    onFailure = [ "ub-db-backup-alert@%N.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${test}/bin/ub-db-backup-test";
      TimeoutStartSec = "18h";
    };
    startAt = "Mon *-*-* 04:00:00 America/New_York";
  };

  # Same Discord webhook as the ZFS alerts.
  systemd.services."ub-db-backup-alert@" = {
    description = "Tell Discord that %i failed";
    path = with pkgs; [ curl jq coreutils ];
    scriptArgs = "%i";
    script = ''
      hook=$(tr -d '[:space:]' < /var/lib/opnix/secrets/zfs/discord_webhook)
      jq -n --arg c "**$1** failed on kokuzo. Details: \`journalctl -u $1\`" '{content: $c}' \
        | curl -fsS --max-time 30 -H 'Content-Type: application/json' -d @- -o /dev/null -K <(printf 'url = "%s"\n' "$hook")
    '';
    serviceConfig.Type = "oneshot";
  };
}
