{
  flake.features.envsubst.homeManager =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      options.dotfiles.envsubst.package = lib.mkOption {
        type = lib.types.package;
        default = pkgs.envsubst;
        description = "envsubst package to install.";
      };

      config.home.packages = [ config.dotfiles.envsubst.package ];
    };
}
