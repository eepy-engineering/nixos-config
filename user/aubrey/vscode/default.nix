{
  pkgs,
  isDesktop,
  ...
}:
{
  programs.vscodium = {
    enable = isDesktop;
    package = pkgs.vscodium;
    mutableExtensionsDir = false;

    profiles.default = {
      userSettings = builtins.fromJSON (builtins.readFile ./vscode_settings.json);
      enableUpdateCheck = true;
      enableExtensionUpdateCheck = true;

      extensions = with pkgs.vscode-marketplace; [
        # theming
        trag1c.gleam-theme
        vscode-icons-team.vscode-icons

        # nix
        mkhl.direnv
        jnoortheen.nix-ide

        # dx
        wakatime.vscode-wakatime
        vscodevim.vim
        tauri-apps.tauri-vscode
        bradlc.vscode-tailwindcss
        slint.slint

        # languages
        # nightly breaks on vscodium rn
        pkgs.open-vsx.rust-lang.rust-analyzer
        # pkgs.fenix.rust-analyzer-vscode-extension
        tamasfe.even-better-toml
        thenuprojectcontributors.vscode-nushell-lang
        mkornelsen.vscode-arm64
        ms-vscode.cpptools-extension-pack
        llvm-vs-code-extensions.vscode-clangd
        svelte.svelte-vscode
        ms-vscode.cmake-tools
        surendrajat.apklab
        loyieking.smalise
        denoland.vscode-deno
        pbkit.vscode-pbkit
        ms-python.python
        haskell.haskell
        pkgs.open-vsx.justusadam.language-haskell
        ocamllabs.ocaml-platform
        mshr-h.veriloghdl
        veryl-lang.veryl-vscode
        sunshaoce.risc-v
        zixuanwang.linkerscript
        oven.bun-vscode
        wgsl-analyzer.wgsl-analyzer
        geequlim.godot-tools
        pest.pest-ide-tools
        tohoyn2.guile-vscode
        myriad-dreamin.tinymist
        tomoki1207.pdf
        theqtcompany.qt-qml
        theqtcompany.qt-ui
        theqtcompany.qt-core
        ziglang.vscode-zig
        spade-lang.spade-syntax
        pkgs.open-vsx.mechazawa.vscode-spade-lsp
        basdp.language-gas-x86
        lu4nscr1pt1ng.fasm2-studio
        bitlang.cobol
        pkgs.open-vsx.evzen-wybitul.magic-racket
        macabeus.vscode-fluent
        jetbrains.kotlin-server # intellisense only?
        leanprover.lean4
      ];
    };
  };

  home.packages = with pkgs; [
    pest-ide-tools
    clang-tools
    zls
    racket
  ];
}
