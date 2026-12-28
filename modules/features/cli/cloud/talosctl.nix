{
  flake.features.talosctl.homeManager =
    { pkgs, ... }:
    {
      home.packages = [
        pkgs.custom.talosctl
      ];
    };
}
