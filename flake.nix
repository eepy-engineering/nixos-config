{
  description = "Aubrey and Rose's NixOS Configuration";

  inputs = {
    # Use the unstable NixPkgs branch
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-master.url = "github:nixos/nixpkgs/master";
    nixpkgs-stable.url = "github:nixos/nixpkgs/release-25.05";

    # Use community VSCode extensions
    extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Use home-manager
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # add tetra's user
    tetra-config = {
      url = "github:tetraxile/nixos-config";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    # Use OpNix for secrets
    opnix = {
      url = "github:Sanae6/opnix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    fcitx-passthrough = {
      url = "github:Sanae6/fcitx5-passthrough";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Applications
    zen-browser = {
      # fix: revert to youwen5 when resolved upstream
      url = "github:youwen5/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index = {
      url = "github:nix-community/nix-index";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nu-scripts = {
      url = "github:nushell/nu_scripts";
      flake = false;
    };
    surfer = {
      url = "git+https://gitlab.com/surfer-project/surfer.git/?submodules=1";
      flake = false;
    };
    swim = {
      url = "git+https://gitlab.com/spade-lang/swim.git/?submodules=1";
      flake = false;
    };
    O10editor = {
      url = "github:Sanae6/010editor-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pia = {
      url = "path:./system/puppygirl/networking/pia-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Fenix (Rust)
    fenix = {
      url = "github:nix-community/fenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Microvm
    microvm = {
      url = "github:microvm-nix/microvm.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # nixGL
    nixGL = {
      url = "github:nix-community/nixGL";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Neovim Plugins
    spade-nvim = {
      url = "github:ethanuppal/spade.nvim";
      flake = false;
    };

    komisch-mono = {
      url = "github:Sanae6/komisch-mono-font";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    catppuccin.url = "github:catppuccin/nix";
    nixcord.url = "github:FlameFlag/nixcord";

    nixpkgs-smowiki.url = "github:nixos/nixpkgs/cf2189fe1559195d441e39d77127fbad17e83101";
    nixpkgs-ghidra.url = "github:nixos/nixpkgs/b2433d29596bc700a008ba0c70aa1659e7595b0c";

    tangled.url = "git+https://tangled.org/did:plc:j5hmlfdrwkvtxm7cjmu7j2is";

    opentmux.url = "git+https://codeberg.org/opentmux/opentmux.git";

    # writ: short-lived, phone-approved, recorded SSH access for agents
    # (kokuzo runs an outpost). Private, so fetched over SSH with whoever
    # deploys' own GitHub key.
    writ = {
      url = "git+ssh://git@github.com/roobscoob/writ.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      nixpkgs,
      nixpkgs-stable,
      nixpkgs-master,
      nixpkgs-smowiki,
      nixpkgs-ghidra,
      home-manager,
      opnix,
      extensions,
      zen-browser,
      nix-index,
      fenix,
      pia,
      microvm,
      nixGL,
      O10editor,
      catppuccin,
      fcitx-passthrough,
      komisch-mono,
      opentmux,
      ...
    }:
    let
      lib = nixpkgs.lib;
      overlays = [
        extensions.overlays.default
        fenix.overlays.default
        nixGL.overlay
        (
          final: prev:
          {
            stable-pkgs = import nixpkgs-stable {
              system = final.stdenv.hostPlatform.system;
            };
            master-pkgs = import nixpkgs-master {
              system = final.stdenv.hostPlatform.system;
            };
            smowiki-pkgs = import nixpkgs-smowiki {
              system = final.stdenv.hostPlatform.system;
            };
            ghidra-pkgs = import nixpkgs-ghidra {
              system = final.stdenv.hostPlatform.system;
            };
            opnix = opnix.packages.${final.stdenv.hostPlatform.system}.default;
            zen-browser = zen-browser.packages.${final.stdenv.hostPlatform.system}.default;
            # nix-index = nix-index.packages.${final.stdenv.hostPlatform.system}.default.overrideAttrs (
            #   prev: with final; {
            #     buildInputs = [
            #       zstd
            #       sqlite
            #     ];
            #     nativeBuildInputs = [ pkg-config ];
            #   }
            # );
            home-manager = home-manager.packages.${final.stdenv.hostPlatform.system};
            _010editor = O10editor.packages.${final.stdenv.hostPlatform.system}.default;
            fcitx-passthrough = fcitx-passthrough.packages.${final.stdenv.hostPlatform.system}.default;
            komisch-mono = komisch-mono.packages.${final.stdenv.hostPlatform.system}.komisch-mono;
            opentmux = opentmux.packages.${final.stdenv.hostPlatform.system}.opentmux.overrideAttrs {
              checkPhase = ''
                runHook preCheck
                runHook postCheck
              '';
            };
          }
          // (import ./packages final)
        )
      ]
      ++ import ./overlays;
      overlaysModule = _: { nixpkgs.overlays = overlays; };
      configs = {
        rose-desktop = {
          # rose's desktop
          isDesktop = true;
          system = "x86_64-linux";
        };
        puppygirl = {
          # aubrey's laptop
          isDesktop = true;
          allowDirty = true;
          system = "x86_64-linux";
        };
        kokuzo = {
          # nas
          isDesktop = false;
          allowDirty = false;
          system = "x86_64-linux";
        };
        compute = {
          # compute
          isDesktop = false;
          allowDirty = false;
          system = "x86_64-linux";
        };
        kerguelen = {
          isDesktop = false;
          allowDirty = false;
          system = "x86_64-linux";
        };
      };
      hmUsers = [
        "aubrey"
        "rose"
      ];
      systemConfigs =
        let
          buildConfig =
            name: config:
            lib.nixosSystem {
              system = config.system;
              specialArgs = {
                inherit
                  inputs
                  opnix
                  microvm
                  ;
                isDesktop = config.isDesktop;
                hostName = name;
              };
              modules = [
                overlaysModule
                home-manager.nixosModules.home-manager
                pia.nixosModules.${config.system}.default
                ./system/${name}/configuration.nix
                {
                  system.configurationRevision =
                    inputs.self.rev or (
                      if builtins.getEnv "NIXOS_ALLOW_DIRTY" != "" then
                        inputs.self.dirtyRev or "dirty"
                      else
                        throw "Refusing to build without a clean Git revision."
                    );
                }
              ];
            };
        in
        builtins.mapAttrs buildConfig configs;
    in
    {
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-tree;
      inherit inputs;

      packages.x86_64-linux = import ./packages (
        import nixpkgs {
          system = "x86_64-linux";

          overlays = overlays;
          specialArgs = {
            inherit inputs;
          };

          config = {
            allowUnfree = true;
            allowInsecurePredicate = pkg: true;
          };
        }
      );

      nixosConfigurations = systemConfigs;

      homeConfigurations =
        let
          buildConfig =
            username: hostname: config:
            home-manager.lib.homeManagerConfiguration {
              pkgs = import nixpkgs {
                system = config.system;
                inherit overlays;

                config = {
                  allowUnfree = true;
                  allowInsecurePredicate = pkg: true;
                };
              };
              extraSpecialArgs = {
                inherit inputs opnix;
                isDesktop = config.isDesktop;
                hostName = hostname;
              };
              modules = [
                overlaysModule
                ./user/${username}
              ];
            };
          configPairs = lib.attrsets.mapAttrsToList lib.attrsets.nameValuePair configs;
          buildConfigs = lib.lists.flatten (
            map (
              username:
              map (config: {
                "${username}@${config.name}" = buildConfig username config.name config.value;
              }) configPairs
            ) hmUsers
          );
        in
        lib.attrsets.mergeAttrsList buildConfigs;
    };
}
