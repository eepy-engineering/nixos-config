{
  pkgs,
  lib,
  ...
}:
{
  programs = {
    nushell = {
      enable = true;
      package = pkgs.nushell;
      loadSessionVariables = false;
      configFile.source = lib.mkAfter ./config.nu;
      extraConfig = ''
         def "nu-complete zoxide path" [context: string] {
         let parts = $context | split row " " | skip 1
             {
               options: {
                 sort: false,
                 completion_algorithm: substring,
                 case_sensitive: false,
               },
               completions: (^zoxide query --list --exclude $env.PWD -- ...$parts | lines),
             }
           }
        def --env --wrapped z [...rest: string@"nu-complete zoxide path"] {
          __zoxide_z ...$rest
        }

        ${builtins.readFile ./commands.nu}
      '';
    };

    carapace = {
      enable = true;
      enableNushellIntegration = true;
    };

    starship = {
      enable = true;
      enableNushellIntegration = true;
      presets = [
        "plain-text-symbols"
      ];
    };
  };
}
