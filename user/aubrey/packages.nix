{
  pkgs,
  isDesktop,
  ...
}:
{
  home.packages =
    with pkgs;
    [
      ripgrep
      inetutils
      hactool
      waypipe
      (python3.withPackages (
        ps: with ps; [
          pyghidra
        ]
      ))
    ]
    ++ (
      if isDesktop then
        [
          # development
          gitkraken
          jetbrains.rider
          # jetbrains.clion
          intellij-idea
          # jetbrains.rust-rover
          android-studio
          bruno
          renderdoc
          avalonia-ilspy
          nixfmt-tree
          nixd
          logisim-evolution
          arduino
          arduino-cli
          platformio
          bun
          zellij
          gamemakerEnv
          wgsl-analyzer
          godot-mono
          # broke 11-11-2026
          # surfer
          # spade
          # swim
          switch-toolbox
          jdk25
          scrcpy
          fsautocomplete
          tinymist

          # reading
          foliate

          # art
          krita
          material-maker
          blender
          lmms-full
          pinta

          # school
          lorien
          texliveFull
          texstudio
          graphviz
          libreoffice-qt
          typst
          typstyle
          mupdf

          # social
          (discord-canary.override { withVencord = true; })
          thunderbird
          zulip

          # web
          chromium
          tor-browser

          # media
          strawberry
          nicotine-plus
          pavucontrol
          puddletag
          syncplay
          mpv
          transmission_4-qt
          vlc
          cmus
          cmusfm
          jellyfin-desktop

          # games
          prismlauncher
          ryubing
          osu-lazer-bin
          everest-mons
          archipelago
          wineWow64Packages.waylandFull
          (bottles.override { removeWarningPopup = true; })
          thcrap-steam-proton-wrapper

          # tools
          wl-clipboard
          obsidian
          filezilla
          fontpreview
          acpi
          nautilus
          bluetui
          croc
          jq
          kdePackages.qttools
          kdePackages.kdeconnect-kde
          pciutils
          perf
          v4l-utils
          pkgs.android-tools
          dive
          gdb
          lldb
          llvmPackages.bintools-unwrapped
          remmina
          qpwgraph
          _010editor
          libfaketime
          imhex
          xxd
          foot

          # desktop
          wev
          xev
          playerctl
          brightnessctl
          swaylock
          swayidle
          mako
        ]
      else
        [ ]
    );
}
