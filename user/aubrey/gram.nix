{ isDesktop, pkgs, ... }:
{
  programs.gram = {
    enable = isDesktop;
    # todo: extensions
    #   see https://gram-editor.com/docs/languages
    #   tinymist missing systemwide
    #   https://tangled.org/niklaskorz.eu/nix-gram-extensions
    # todo: entire config in nix

    #    extensions = [
    #      "lua"
    #      "nix"
    #      "nushell"
    #      "vscode-dark-plus"
    #      "wgsl"
    #    ];
    #    userSettings = {
    #      features = {
    #        copilot = false;
    #      };
    #      telemetry.metrics = false;
    #      vim_mode = true;
    #      load_direnv = "shell_hook";
    #      buffer_font_family = "Comic Mono";
    #      buffer_font_fallbacks = [ "Zed Plus Mono" ];
    #      autosave.after_delay.milliseconds = 300;
    #      relative_line_numbers = true;
    #    };
  };
}
