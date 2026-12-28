{
  flake.features.ghostty.homeManager =
    { pkgs, lib, ... }:
    let
      ghostty = if pkgs.stdenv.hostPlatform.isDarwin then pkgs.ghostty-bin else pkgs.ghostty;
      # Opens a new Ghostty window in the given directory (or the parent of a
      # given file), defaulting to the current directory.
      ghosttyHere = pkgs.writeShellApplication {
        name = "ghostty-here";
        runtimeInputs = lib.optional pkgs.stdenv.hostPlatform.isLinux pkgs.util-linux;
        text = ''
          dir=''${1:-$PWD}
          if [ ! -d "$dir" ]; then
            dir=$(dirname "$dir")
          fi
          dir=$(cd "$dir" && pwd)
        ''
        + (
          if pkgs.stdenv.hostPlatform.isDarwin then
            # Launching the terminal from Ghostty's CLI is unsupported on macOS.
            ''
              open -na "${ghostty}/Applications/Ghostty.app" --args --working-directory="$dir"
            ''
          else
            ''
              setsid -f "${ghostty}/bin/ghostty" --working-directory="$dir" >/dev/null 2>&1
            ''
        );
      };
    in
    {
      home.packages = [
        ghostty
        ghosttyHere
      ];
      programs.zsh.shellAliases.gt = "ghostty-here";
      # Ghostty converts points at 72 DPI on macOS and 96 DPI elsewhere, so
      # 12pt on Linux renders at the same logical size as 16pt on macOS.
      xdg.configFile."ghostty/config".text = ''
        font-size = ${if pkgs.stdenv.hostPlatform.isDarwin then "16" else "12"}
      ''
      + builtins.readFile ./config;

      home.file = lib.mkIf (pkgs.stdenv.hostPlatform.isDarwin) {
        "Library/Services/Open Terminal Here.workflow".source = ./${"Open Terminal Here.workflow"};
      };
    };
}
