{ inputs, ... }:
{
  # writ's outpost: SSH on 100.70.181.9:2222 for agents holding a short-lived
  # certificate approved on Rose's phone. Commands run as the `agent` user
  # (uid 2222, home /var/lib/writ-agent), and each one and its output is
  # recorded on the writ server (writ.tailc38f.ts.net, k3s namespace writ).
  #
  # The config, with the outpost's token and the pinned CA, lives outside the
  # store at /var/lib/writ-outpost/outpost.json; it's already there. Until this
  # is deployed the same user and unit are made by hand (writ's
  # deploy/kokuzo/outpost-temporary.sh), which a reboot undoes.
  imports = [ inputs.writ.nixosModules.outpost ];
  services.writ-outpost.enable = true;
}
