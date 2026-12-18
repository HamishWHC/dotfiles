{
  perSystem =
    { pkgs, ... }:
    {
      packages.dfu = pkgs.writeShellApplication {
        name = "dfu";
        runtimeInputs = [
          pkgs.git
          pkgs.gum
          pkgs.unstable.just
        ];
        text = ''
          dir_file="''${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/dir"
          if [ ! -f "$dir_file" ]; then
            echo "dfu: $dir_file not found" >&2
            exit 1
          fi
          dotfiles_dir="$(<"$dir_file")"
          cd "$dotfiles_dir"

          git pull

          if gum confirm "Switch to the updated dotfiles?"; then
            just switch
            exit 0
          fi
          exit 1
        '';
      };
    };
}
