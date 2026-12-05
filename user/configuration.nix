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
      "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQC52QoFhiAwBDNc0LmZ75j7Nm3SXH5oESSbFqTLSHjv788xNxWICb4Xsd8B9emMq2YP+g22BwR7+vE2qlk04LGEyKlk7ImUQhr/CKwncDTGEgHFCDGuj53xfINu76U00qDJZLicCu3WitBPUVhJ2Zcgutia8kD6DFrBM8sK9HYjPNI4oNdEMHw0T4b7595EqxEtgzAtMAZeovrSo90fMlgJlTf8+MIFJqoLSnWirK8xqvscjaHJoZY0T6PCgfMWKXrE3OfxTnsr7twepDpMlq8TsMLDqySYcpi19+WyPZTc72xFpLKCkPLnEaJqg0suf5TUDW6re69+c3VoTdPHFe74eXcodP0o7UCfeKRSpnXm2ooKxuU/H8Zz5JAKfjptiPXPHGQmPskmM8Sqmxt+JGIh2+V7OT+VANJD7axSQpQS5+Opn3hdyUYuFSW/JLKjvWkHpsCvEZx5ktTXVXp3p1o+UusqPifMxyKR4xj6EOr6uUPDWNisH6JqVjv+50Ri17W+SU9KbAyxT8UtL0f/BBZjzxzijwwmivE8rbebwRne/bcr/Hnf5ivcIeCRSoG67uU6QM6jAZToYEKGGId2XWUmDKPGer1vuiucnHCQx5M1r+wrAvS4TXP+fr/GYMbN0dI1VFrpBB9Ki8kIaGNvpzT4n6Qgje+djRYD3sktKH+TTQ=="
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
      "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCzuBfo/pqSQ1hudD/Nkam6MN1o4O+aZKx1ITOzhRftbVQGmIedcbMG1fY9pLHaJSdxV3NHerdaFy24WVB3d9Li4NSyH4EY10XwW5w7PVhPbKX4DeQGHWtv9Ol+2QoFsi7ZVIl5Qu9Xxd6xThumxHWGO/Bj0uFz74ApXLJBq3d/b++lvOtqKI08QxK7f5xVASA8ZARx+pSZtxaEYViw9N7aVfcGe9A5r/bTRcpeVrk/a7a/GixQxmK5khGHy6rXmL+thGp219yt3tZEOkA8OETyKVEpv79cbEkV/0cIVM9Fze697ha4M3OUb5djycP7NaIlOqiI1pw8+icfNjwtyJKVKYR7xbSs2Z3CdYQYx4GRUS7JWo/7PIlXIGdrHkpBKXTx5DQqoVkTuHZ1Ty0P9JQhyIgpn0P9pvOIMw0NM+NYtNFKy4i7lEVfPbDHV9KlaTjES9L01EnDCBwCQOjFmJlXJZWCI/CqL/8Yusqgvgk68wi12MOEibdfLSdyhpcquvxRRE94rH4mOmYKVq5bVm27SFFM9XOurG5Nq7PFKRU3SZYdn14+GIqMahgWKZd6k7xhr9F1btgvve2rWh8NPZ5VPIW1t1ZnkdA0kMar1gduab0hisspdlYVs1lIf/2pXV4nJHsJJ7RnvRTDatGsKyLapTijGopy2dV1uYQze3EaLQ== waltermin"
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
      "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQDv15kkzKHy29bLA9GbZSqVDP1tgNXnHFqhBFosHILw8/htlE1MoSVrOQKqZAQyi/gzEkqXSSkouXpgg1v8R3fgP8O0lIX5WZtx3vlSjfMDJ00HKUKVTzrZ+zULFEZddIZivhbD0tOZukKD6CQJPVYNbJ86WRYQn64qnPlUh+To8QMRYDsh0W9/RXPsX1i5NK9Tv3Qr290AV2FAC5BAQ8nPULtJBGBvGVluKvBAJa3xV/96s5GNAohn0snI8FGL9MS4CJl9Sb4YheyjXEp80e8VIbdNfURP8EJYXhSDWClv95G/yExx8/qLPcXUBueHAKhnvsU6FFtenXY1HeDVq/dljAk0NnlpElCVLsxrEcx1G1KZAmXlxzYgJfoYnWmGH0AEk193Tts0AnVxhsmxT5fY0NPAbKFj/vSw+B04XYxR6qKmvDBiNMjF1S8TCkEVsl+gq9dLVYaJ2Sdd8DdN7eHYcDfh0mXlPnEV1ybAf1DvZ/+5QKg0FNvZ57CiRPl2+Va49lYbqUjHqqd6XEVT16w0M0W/avEJe1eI+8U4QgKkXyVcR+iemdYaDHxNqVc8KaGPD2zmrLXBBgZ6D1+SQcTMpsLCYNFXAwG4qD0N1NPfVJyUEnodrb3xtBWofZKX8oclF3C0Hjn6Pk1SdRjstFHTwPUWbOLJudQ5jLSV9Um7oQ== cyrene::26.12.03"
    ];
  };
}
