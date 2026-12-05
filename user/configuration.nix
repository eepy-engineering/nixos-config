args@{
  pkgs,
  config,
  isDesktop,
  specialArgs,
  ...
}:
{
  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;
  home-manager.backupFileExtension = "hmbak";
  environment.pathsToLink = [
    "/share/xdg-desktop-portal"
    "/share/applications"
  ];

  programs._1password-gui.enable = isDesktop;
  programs._1password.enable = true;

  users.groups.plugdev = { };
  users.groups.media = { };

  home-manager.extraSpecialArgs = specialArgs;
  # Rose's user
  home-manager.users.rose = import ./rose/home.nix args;
  users.users.rose = {
    isNormalUser = true;
    description = "Rose Kodsi-Hall";
    extraGroups = [
      "networkmanager"
      "wheel"
      "bluetooth"
      "media"
      "libvirtd"
      "kvm"
    ];
    shell = pkgs.nushell;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKpmuAVPQUMOZhy+a/54Rh/vwbhx9j5HU2rnhyExw01r"
    ];
  };

  # Aubrey's user :3
  users.users.aubrey = {
    isNormalUser = true;
    description = "Aubrey";
    extraGroups = [
      "wheel"
      "plugdev"
      "networkmanager"
      "wireshark"
      "libvirtd"
      "kvm"
      "bluetooth"
      "media"
      "adbusers"
      "podman"
    ];
    shell = pkgs.nushell;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJZn43IczAtHI49eULTaA3GY7Zdoy/gqeEIhev/3ub09"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAP7gUFYVgHwwMnB2/tU1DMqzvMvA+CywlCSQnKUqola tetraxile@proton.me"
    ];
  };
  home-manager.users.aubrey = {
    imports = [
      ./aubrey
    ];
  };
  programs._1password-gui.polkitPolicyOwners = [
    "rose"
    "aubrey"
  ];

  users.users.tetra = {
    isNormalUser = true;
    enable = !isDesktop || config.networking.hostName == "puppygirl";
    description = "tetra";
    shell = pkgs.zsh;
    extraGroups = [
      "media"
      "wheel"
    ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOmGxomnzFUz6CMy9NyghrhN1vQ0oeFw2bBdJEd6M9uH tetraxile@proton.me"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMfXC+Ahq8kKXBPJK0IGbsvugMHYF3J8HF8ncWrGjp8v tetra@catbox"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAP7gUFYVgHwwMnB2/tU1DMqzvMvA+CywlCSQnKUqola tetraxile@proton.me"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINAUNRnulqRiphNYZ0+VxhK3T3n83JSHM/JclIxzSpJp tetra@halastjarna.rocks"
    ];
  };
  # home-manager.users.tetra = import "${args.inputs.tetra-config.outPath}/home";
  programs.zsh.enable = true;

  # Walter's user
  users.users.walter = {
    isNormalUser = true;
    description = "Walter Min";
    extraGroups = [
      "wheel"
      "media"
    ];
    shell = pkgs.bash;
    openssh.authorizedKeys.keys = [
      "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCOJGRyAn1LVGP17eKMCHV0CDf+1Iyyltd2q1xSa1hS4AoIxdu07mHLFpnSmp/T9t4JMnWhp3eIIlFtolx4oMAXewH/JWL0H6i6CGhe91zhiwGEaxDmB0tZhCORrc8ApJQSHaHgwvziOjwQrtLYLIP4Tp8nojIlT/Rv5T+UAEAlnCV7hFxdbPf5x4s8CKOAj70H0wHlbn6BDuRjnld8dFqkmb4oNyIfxCyDvxw6ZKTTIz6l8EaBeyiIjl7FB4uyfaTPevhT82V8MEAtvs3UNvKSeXUuc1KZxTMKuys6L/qlEezp8uYMs3gHrTHkCJmqYAzMjVk2JFRCoaRKWCgI4hpJ"
    ];
  };

  # Cyrene's user
  programs.fish.enable = true;
  users.users.cysabi = {
    isNormalUser = true;
    description = "Cyrene";
    extraGroups = [
      "wheel"
      "media"
    ];
    shell = pkgs.fish;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGeT8qUWVfr1OQZJ/vs19tX1iYtOcrpi0KuouVWa8Hw/"
    ];
  };
}
