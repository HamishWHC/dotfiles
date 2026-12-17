{ self, ... }: {
  flake.features.browsers = {
    darwin = { config, lib, username, ... }: {
      imports = [ self.features.velja.darwin ];

      homebrew.casks = lib.mkIf config.home-manager.users.${username}.dotfiles.browsers.chromium.enable [
        "ungoogled-chromium"
      ];
    };
    homeManager = { config, lib, pkgs, ... }: {
      imports = [
        self.features.firefox.homeManager
        ./selector/_home.nix
      ];

      options.dotfiles.browsers.chromium.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to install Ungoogled Chromium.";
      };

      # Stable, because Hydra builds unstable's aarch64-linux Chromium late and
      # compiling it locally takes hours.
      config.home.packages = lib.mkIf (
        pkgs.stdenv.hostPlatform.isLinux && config.dotfiles.browsers.chromium.enable
      ) [ pkgs.ungoogled-chromium ];
    };
  };
}
