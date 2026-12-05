{ pkgs, ... }: {
  programs.tmux = {
    enable = true;
    mouse = true;
    package = pkgs.opentmux;
  };
}
