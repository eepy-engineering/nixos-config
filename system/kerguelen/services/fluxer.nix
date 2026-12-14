{ lib, ... }: {
  virtualisation.oci-containers.containers.fluxer = {
    image = "ghcr.io/fluxerapp/fluxer:2026.1211.21323";
    environmentFiles = [ "/persist/fluxer/fluxer.env" ];
    volumes = [ "fluxer-data:/persist/fluxer/data" ];
    ports = [
      "3003:8080"
      # "3003:443"
      # "3003:443/udp"
      "7881:7881"
      "7882:7882/udp"
    ];
    extraOptions = [
      "--sysctl=net.ipv4.ip_unprivileged_port_start=0"
      "--stop-timeout=130"
    ];
  };
  systemd.services.podman-fluxer.serviceConfig.TimeoutStopSec = lib.mkForce 150;
  networking.firewall.allowedTCPPorts = [
    80
    443
    7881
  ];
  networking.firewall.allowedUDPPorts = [
    443
    7882
  ];
}
