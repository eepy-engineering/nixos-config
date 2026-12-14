{ pkgs, config, ... }:
let
  domain = "sanae6.ca";
  http2 = true;
in
{
  services = {
    nginx = {
      enable = true;
      package = pkgs.master-pkgs.nginxStable;
      appendHttpConfig = ''
        map $http_upgrade $fluxer_connection_upgrade {
          default upgrade;
          ${"''"}      close;
        }
      '';
      virtualHosts = {
        ${domain} = {
          inherit http2;
          forceSSL = true;
          useACMEHost = domain;
          serverAliases = [
            "www.${domain}"
            "aubrey.${domain}"
          ];
          acmeRoot = null;
          locations = {
            "/" = {
              return = "200 '<html><body>Hi, I&apos;m Aubrey!</body></html>'";
              extraConfig = ''
                default_type text/html;
              '';
            };
            "~ ^/(\\.well-known/(oauth-|atproto-did)|@atproto|oauth|xrpc)" = {
              proxyPass = "http://localhost:3001";
              extraConfig = ''
                proxy_set_header X-Real-IP $remote_addr;
                proxy_set_header Host $host;
                proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
                proxy_http_version 1.1;
                proxy_set_header Upgrade $http_upgrade;
                proxy_set_header Connection $connection_upgrade;
              '';
            };
          };
        };
        "knot.${domain}" = {
          inherit http2;
          forceSSL = true;
          useACMEHost = domain;
          acmeRoot = null;
          locations = {
            "/" = {
              proxyPass = "http://localhost:3002";
              extraConfig = ''
                proxy_set_header X-Real-IP $remote_addr;
                proxy_set_header Host $host;
                proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
                proxy_http_version 1.1;
              '';
            };
            "/xrpc/com.atproto.sync.subscribeRepos" = {
              proxyPass = "http://localhost:3002";
              extraConfig = ''
                proxy_set_header X-Real-IP $remote_addr;
                proxy_set_header Host $host;
                proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
                proxy_http_version 1.1;
                proxy_set_header Upgrade $http_upgrade;
                proxy_set_header Connection $connection_upgrade;
              '';
            };
          };
        };
        "fluxer.${domain}" = {
          inherit http2;
          forceSSL = true;
          useACMEHost = domain;
          acmeRoot = null;
          extraConfig = ''
            client_max_body_size 512m;
          '';
          locations = {
            "/" = {
              proxyPass = "http://localhost:3003";
              extraConfig = ''
                proxy_http_version 1.1;

                proxy_set_header Host            $host;
                proxy_set_header Upgrade         $http_upgrade;
                proxy_set_header Connection      $fluxer_connection_upgrade;
                proxy_set_header X-Forwarded-For $remote_addr;

                proxy_read_timeout 3600s;
                proxy_send_timeout 3600s;
                proxy_request_buffering off;
                proxy_buffering off;
              '';
            };
          };
        };
        "git.${domain}" = {
          inherit http2;
          forceSSL = true;
          useACMEHost = domain;
          acmeRoot = null;
          locations = {
            "/".proxyPass = "http://localhost:3000";
          };
        };
        "slides.${domain}" = {
          inherit http2;
          forceSSL = true;
          useACMEHost = domain;
          acmeRoot = null;
          locations = {
            "/".proxyPass = "http://localhost:8080";
            "/ws" = {
              proxyPass = "http://localhost:3200";
              extraConfig = ''
                proxy_set_header X-Real-IP $remote_addr;
                proxy_set_header Host $host;
                proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
                proxy_http_version 1.1;
                proxy_set_header Upgrade $http_upgrade;
                proxy_set_header Connection $connection_upgrade;
              '';
            };
          };
        };
        "traccar.${domain}" = {
          inherit http2;
          forceSSL = true;
          useACMEHost = domain;
          acmeRoot = null;
          locations = {
            "/client" = {
              extraConfig = ''
                rewrite /client(.*) /$1 break;
              '';
              proxyPass = "http://localhost:5055";
            };
            "/".proxyPass = "http://localhost:8082";
          };
        };
      };
    };
  };

  opnix = {
    secrets = [
      {
        path = "acme/cloudflared-token";
        reference = "op://Services/ukk5kznpvyely52fwzlrdyonxa/password";
      }
    ];
    users = [ config.services.nginx.user ];
    services = [ "acme-order-renew-sanae6.ca.service" ];
  };

  security.acme = {
    acceptTerms = true;
    defaults = {
      email = "aubrey@sanae6.ca";
      server = "https://acme-v02.api.letsencrypt.org/directory";
      dnsProvider = "cloudflare";
      environmentFile = pkgs.asOpnixPath "acme/cloudflared-token";
      extraLegoFlags = [
        "--dns.propagation.disable-rns=true"
        "--dns.resolvers=1.1.1.1,1.0.0.1"
      ];
    };
    certs = {
      ${domain} = {
        extraDomainNames = [ "*.sanae6.ca" ];

        group = "nginx";
        reloadServices = [ "nginx" ];
        # location of your CLOUDFLARE_DNS_API_TOKEN=[value]
        # https://www.freedesktop.org/software/systemd/man/latest/systemd.exec.html#EnvironmentFile=
      };
    };
  };
}
