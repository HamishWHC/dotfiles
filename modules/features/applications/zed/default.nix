{
  flake.features.zed.homeManager =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
      zed = if isDarwin then pkgs.callPackage ./_package.nix { } else pkgs.unstable.zed-editor;

      # The bundled CLI opens the app bundle it lives in. Point it at the copy
      # Home Manager installs into Applications, not the one in the Nix store.
      zedCli = pkgs.runCommand "zed-cli" { } ''
        mkdir -p "$out/bin"
        ln -s ${
          lib.escapeShellArg "${config.home.homeDirectory}/${config.targets.darwin.copyApps.directory}/Zed.app/Contents/MacOS/cli"
        } "$out/bin/zed"
      '';

      # Config files are copied rather than symlinked so they can be edited
      # locally. A file is only replaced while it still matches what was last
      # deployed; otherwise the switch warns and leaves it alone.
      configFiles = {
        "settings.json" = ./settings.json;
        "themes/vscode-dark-plus.json" = ./vscode-dark-plus.json;
      };
      configDir = "${config.xdg.configHome}/zed";
      stateDir = "${config.xdg.stateHome}/dotfiles/zed";
      coreutils = "${pkgs.coreutils}/bin";
      deployFile = name: source: ''
        deployZedConfig ${lib.escapeShellArgs [
          "${source}"
          (builtins.hashFile "sha256" source)
          "${configDir}/${name}"
          "${stateDir}/${name}.sha256"
        ]}
      '';
    in
    {
      home.packages = [ zed ] ++ lib.optional isDarwin (lib.hiPrio zedCli);

      sops.secrets.zed-github-token.key = "github_token";

      # Zed authenticates GitHub release lookups (used to download extensions'
      # language servers) with GITHUB_TOKEN from its process environment. The
      # signed bundle cannot be wrapped, but when launched outside a terminal
      # Zed imports the environment of `zsh -l -i -c`, which inherits Zed's
      # __CFBundleIdentifier. Export the token only to that shell (and so to
      # Zed and its children), not to every shell.
      programs.zsh.envExtra = lib.mkIf isDarwin ''
        if [[ "''${__CFBundleIdentifier-}" == dev.zed.Zed && -r ${lib.escapeShellArg config.sops.secrets.zed-github-token.path} ]]; then
          export GITHUB_TOKEN="$(<${lib.escapeShellArg config.sops.secrets.zed-github-token.path})"
        fi
      '';

      home.activation.zedConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        deployZedConfig() {
          local source="$1" hash="$2" target="$3" state="$4"
          local current="" deployed=""

          if [[ -e "$target" ]]; then
            current="$(${coreutils}/sha256sum "$target" | ${coreutils}/cut -d' ' -f1)"
            [[ -f "$state" ]] && deployed="$(<"$state")"
            if [[ "$current" != "$hash" && "$current" != "$deployed" ]]; then
              warnEcho "Not updating $target: it has local changes."
              warnEcho "Copy them into the dotfiles, or delete the file, then switch again."
              return 0
            fi
          fi

          if [[ "$current" != "$hash" ]]; then
            run ${coreutils}/install -D -m 0600 "$source" "$target"
          fi
          run ${coreutils}/mkdir -p "$(${coreutils}/dirname "$state")"
          if [[ ! -v DRY_RUN ]]; then
            printf '%s\n' "$hash" > "$state"
          fi
        }

        ${lib.concatStrings (lib.mapAttrsToList deployFile configFiles)}
      '';
    };
}
