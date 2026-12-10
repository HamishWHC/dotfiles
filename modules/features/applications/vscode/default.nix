{
  flake-file.inputs = {
    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
    };
  };

  flake.features.vscode.homeManager =
    {
      config,
      configDir,
      lib,
      pkgs,
      ...
    }:
    let
      extensions = pkgs.nix-vscode-extensions.usingFixesFrom pkgs.unstable;
      vscodeCli = pkgs.runCommand "vscode-cli" { } ''
        mkdir -p "$out/bin"
        ln -s ${lib.escapeShellArg "${config.home.homeDirectory}/Applications/Home Manager Apps/Visual Studio Code.app/Contents/Resources/app/bin/code"} "$out/bin/code"
      '';
      shared = {
        enable = true;
        mutableExtensionsDir = false;
        profiles.default = {
          enableUpdateCheck = false;
          enableExtensionUpdateCheck = false;
          extensions = with extensions.vscode-marketplace-release; [
            astro-build.astro-vscode
            bazelbuild.vscode-bazel
            bierner.github-markdown-preview
            bierner.markdown-checkbox
            bierner.markdown-emoji
            bierner.markdown-footnotes
            bierner.markdown-preview-github-styles
            bierner.markdown-shiki
            bierner.markdown-yaml-preamble
            bradlc.vscode-tailwindcss
            charliermarsh.ruff
            christian-kohler.path-intellisense
            dangmai.workspace-default-settings
            esbenp.prettier-vscode
            foxundermoon.shell-format
            github.vscode-github-actions
            golang.go
            hashicorp.hcl
            hashicorp.terraform
            jnoortheen.nix-ide
            matthewpi.caddyfile-support
            mechatroner.rainbow-csv
            mhutchie.git-graph
            ms-azuretools.vscode-containers
            ms-kubernetes-tools.vscode-kubernetes-tools
            ms-python.debugpy
            ms-python.python
            ms-python.vscode-pylance
            ms-python.vscode-python-envs
            ms-vscode-remote.remote-ssh-edit
            ms-vscode.hexeditor
            ms-vscode.live-server
            myriad-dreamin.tinymist
            oven.bun-vscode
            oxc.oxc-vscode
            pflannery.vscode-versionlens
            pkief.material-icon-theme
            redhat.java
            redhat.vscode-yaml
            rust-lang.rust-analyzer
            tamasfe.even-better-toml
            thedangander.jsonl-lab
            tomoki1207.pdf
            typescriptteam.native-preview
            vitest.explorer
            yoavbls.pretty-ts-errors
            ziyasal.vscode-open-in-github
          ];
        };
      };
    in
    {
      # The VS Code package's CLI resolves its app bundle in the Nix store, while
      # Home Manager copies the bundle into Applications. Point the CLI at that
      # installed copy so macOS does not treat them as separate applications.
      home.packages = lib.optional pkgs.stdenv.hostPlatform.isDarwin (lib.hiPrio vscodeCli);
      programs.vscode.enable = true;
      # On Linux both editors install the same lib/vscode tree, which collides in
      # the profile. Each launcher uses its own store path, so either can win.
      # On macOS they are separate app bundles, and the CLI shim above must win.
      programs.vscode.package =
        if pkgs.stdenv.hostPlatform.isLinux then lib.hiPrio pkgs.unstable.vscode else pkgs.unstable.vscode;
      programs.vscodium = shared;
      programs.zsh.shellAliases.cdf = "code ${configDir}";

      home.file = lib.mkIf (pkgs.stdenv.hostPlatform.isDarwin) {
        "Library/Services/Open in Visual Studio Code.workflow".source =
          ./${"Open in Visual Studio Code.workflow"};
      };
    };
}
