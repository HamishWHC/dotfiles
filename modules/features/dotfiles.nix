{ self, inputs, ... }: {
  flake.features.dotfiles.homeManager =
    {
      host,
      configDir,
      username,
      pkgs,
      lib,
      system,
      ...
    }:
    let
      drs = pkgs.writeShellScriptBin "drs" ''
        sudo -H ${
          inputs.nix-darwin.packages.${system}.darwin-rebuild
        }/bin/darwin-rebuild switch --flake '${configDir}/.#${host}' "$@"
      '';
    in
    {
      imports = [
        # Tools needed (or heavily recommended) to develop in the repo.
        # Enables tweaking config from the gaming setup, etc.
        self.features.just.homeManager
        self.features.nix-tools.homeManager
        self.features.jq.homeManager
        self.features.uv.homeManager
        self.features.ai.homeManager
      ];

      # Used as the default targets by the repository justfile.
      xdg.configFile."dotfiles/host".text = host;
      xdg.configFile."dotfiles/username".text = username;
      # Used by dfu to find the repository.
      xdg.configFile."dotfiles/dir".text = configDir;

      home.packages =
        with pkgs;
        [
          gum
          bat
          fzf
          ripgrep
          cloc
          self.packages.${system}.dfu
        ]
        ++ lib.optional pkgs.stdenv.hostPlatform.isDarwin drs;
    };
}
