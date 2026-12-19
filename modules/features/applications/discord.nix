{
  flake.features.discord = {
    # darwin = {
    #   homebrew.casks = [ "1password" ];
    # };

    homeManager =
      { pkgs, lib, ... }:
      {
        # Discord has no aarch64-linux build.
        home.packages = lib.optionals (!(with pkgs.stdenv.hostPlatform; isLinux && isAarch64)) [
          pkgs.unstable.discord
        ];
      };
  };
}
