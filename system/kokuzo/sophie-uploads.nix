# Upload access for Rowan's friend Sophie: SFTP only, into /mnt/tank/sophie.
{ pkgs, ... }:
let
  # The folder on tank, which also shows up in the tank Samba share
  folder = "/mnt/tank/sophie";
  # sshd only chroots into a directory that root owns and nobody else can
  # write to, all the way up. /mnt/tank is world-writable, so chroot here
  # instead and bind mount the folder inside it.
  jail = "/srv/sftp/sophie";
in
{
  users.users.sophie = {
    isNormalUser = true;
    description = "Sophie (uploads only)";
    # Fixed, because files on tank outlive the user database
    uid = 1100;
    # No shell, and no home: sshd reads ~/.ssh/authorized_keys before the
    # chroot, so a home inside the folder would let uploads add login keys
    shell = "${pkgs.shadow}/bin/nologin";
    home = "/var/empty";
    createHome = false;
    openssh.authorizedKeys.keys = [
      "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAOvRcoHvKz3dNmTvywuaDa5dczGL88t43onK1z3RKawSboFjKqULCz8Lh422Ho2Za/FHEjp+FsLLmI/j7J6aDD7Y3YLnuU90rgk/0qlYUz1N/VHJxNh7R7cuFx8JWYhPs/RKT5NEuWjHA+7FKpOg9uPFSdlpc1en54pjPwYp8kXtVMuj4s9bTeH+QY5vULb+heA/+uZPaB8PN73+bQLQUuc9/smniqdAyCTqXsEdGJ4UAuNjfljPOrDENwms61v03dz54YnD3azUDbiVTtFFNcLzXvJ784TIiz8NNmhrJvVDLfarQycvTZRS0j2ZhpsqnaaX3+U9LCcn4duV2Yuq9us2L2tVePsx2T+Oa90jzM6rgL58QL9tfTuUzRGhluMUage3DLcciVDGhsOM7e7TEqLhWy2DiOhQDESjKNzGLxCREWQ+xI5uDTQT4wD21x9GY01WGjXLE22T0C0/Jy6MPfLE28SOruh7jhX1jaq7sC7lYoisO1b+jk627nRnonCIGvkfzrG+uxiCIlnvtznwwgqbGRl9RB6KB3QEentfGKV7PqYZg0p6yF98pea2hoaWo0wRvaTO+MIagEeVLDMV8Xvu7aAqs81BQx0hhqBNF58xCxaqCCA563lJQgfF6u+wEqocTIDLmKshMsmEeWc+L5eKN8nQ7kQlnCJwC8Rzg8Oc58cqnswtHY7FhHQGbBodby06aT6xH873g5Xn7d/Qr+1BDoFuNAzvgPV/NaJQo4B/QOag+c4aq/HSkazqUIKFzZkisTnRKnHObxUqox8AE4tF3+i9NYlBAJMcWWQqptuiUljpaOcbBWgvw4CToXoSziDKvTzGAI+Kw8cKC4TUWs8rQEgByrrArhAO9mwGZKVO2pKfrPXn6FmtmQEyfQcdyQTSkvaZPXOB0+EwYqlgXzjUygjaEPMBJ4/zVAZlA67wGD+4hRWcNuJyuSpNEi1+sb2eHq14rGBjDGzk812yhGxdYbpaw+2pWclmPXsC4zDbsBRkl5hQw5I01cyEP+l7IOe6DX5ehe6PXVk6nrxTWsnW4ckNdJctmkiWlCT64J2ceOsXKfMw4IcT4+Pn2ajEQGdRNLIjmu8tYe6i2EVAHuxKrr38M2cninRS5VolQ7rtbqQ9dhT6eG2AzJR3t/DYihFbDuiY2Xy0OR411ZlGapubARwwDzyIMe855NYC0qtEsJjREUgWbj4nIJII8ejEf3nhHgKNFY382u7n4MFqEu9C5N5qW9415VoZR5xRnwf4EnSWI8AEPOqOKv98QE8cBvmt1ZOQWYm67caSnyyWwGalSIGTvJjiEaVn0jNsAtwcS+tTEfnOgm9IW6aRWPatQSJL2YXInPIymYcxkimPATyAlfck6oQgfFpe9+K7fG6qmuelCi9Ab8xOyFB55X0u8g7CZnw9klLWF3FEhttVk9+o/oKeizLSTwMD+HaRqkYnx6/GwpNYdoXNO+brd8i3bvqxmtY/QLHaRXht3ay0M7+jBVcJ3jE7152PBR85jZ4iFXZgPNzNOcEGcj6BNLDxAe4C4wVNwmVY1Wi41v0v9WcJa2L7jmjs8K+M0lLEVqykz+WHPJWQHI4SI2usxsa5y/oFkdf76izUit6xsuomEiv2A5bjtKBZFEqV2wvg1RHioDubFJahAVzV3ZDVrWqxblbWdQ2q/3EHWe3VcrD0b6UyFlhEKfgYS8add8NCmucRNxdh/+hhKxIPuYGUU+K+u0yXO1LFfbi3JJb86HfZ30R/aAymNRjvsYM/+ZicitYQ7SHhwBdGoxAGA9tAMAF+n sophie"
    ];
  };

  systemd.tmpfiles.rules = [
    "d ${folder} 0775 sophie users -"
  ];

  fileSystems."${jail}/uploads" = {
    device = folder;
    fsType = "none";
    options = [
      "bind"
      # A missing upload folder shouldn't stop the NAS from booting
      "nofail"
      "nosuid"
      "nodev"
      "noexec"
    ];
    depends = [ "/mnt/tank" ];
  };

  services.openssh.extraConfig = ''
    Match User sophie
      ChrootDirectory ${jail}
      ForceCommand internal-sftp -d /uploads -u 0002
      AuthenticationMethods publickey
      DisableForwarding yes
      PermitTTY no
    Match all
  '';
}
