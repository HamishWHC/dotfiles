{ self, ... }:
{
  flake.features.chromium = {
    darwin =
      {
        config,
        lib,
        username,
        ...
      }:
      let
        enable = config.home-manager.users.${username}.dotfiles.browsers.chromium.enable;
      in
      {
        imports = [ self.features.velja.darwin ];

        config = lib.mkIf enable {
          homebrew.casks = [ "ungoogled-chromium" ];
          dotfiles.velja.preferredBrowsers."browser:org.chromium.Chromium" = 20;
        };
      };

    homeManager =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        # Stable, because Hydra builds unstable's aarch64-linux Chromium late and
        # compiling it locally takes hours.
        chromium = pkgs.ungoogled-chromium;
        icon = "${chromium}/share/icons/hicolor/48x48/apps/chromium.png";
      in
      {
        options.dotfiles.browsers.chromium.enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to install Ungoogled Chromium.";
        };

        config = lib.mkIf config.dotfiles.browsers.chromium.enable {
          home.packages = lib.mkIf pkgs.stdenv.hostPlatform.isLinux [ chromium ];

          dotfiles.browsers.defaultBrowser.choices = {
            chromium = {
              label = "Chromium";
              inherit icon;
              priority = 20;
              command = ''exec ${chromium}/bin/chromium -- "$@"'';
            };
            chromium-private = {
              label = "Chromium Incognito";
              inherit icon;
              private = true;
              priority = 120;
              command = ''exec ${chromium}/bin/chromium --incognito -- "$@"'';
            };
          };
        };
      };
  };
}
