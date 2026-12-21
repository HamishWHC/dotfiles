{
  # A `default-browser` launcher registered as the XDG default browser. It opens
  # links in the choice stored in its state file, which `--set` updates.
  flake.features.default-browser.homeManager =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.browsers.defaultBrowser;

      # Lowest priority first, then by id so ties are stable.
      choices = lib.sort (a: b: if a.priority == b.priority then a.id < b.id else a.priority < b.priority) (
        lib.mapAttrsToList (id: choice: choice // { inherit id; }) cfg.choices
      );
      defaultChoice = lib.head choices;

      package = pkgs.writeShellApplication {
        name = "default-browser";
        runtimeInputs = [ pkgs.coreutils ];
        text = ''
          state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/default-browser"
          choice=${defaultChoice.id}
          if [[ -r "$state_dir/choice" ]]; then
            read -r choice < "$state_dir/choice" || choice=${defaultChoice.id}
          fi

          if [[ "''${1:-}" == --set ]]; then
            case "''${2:-}" in
              ${lib.concatMapStringsSep "|" (c: c.id) choices}) ;;
              *) echo 'Invalid browser choice' >&2; exit 1 ;;
            esac
            mkdir -p "$state_dir"
            choice_file=$(mktemp "$state_dir/choice.XXXXXX")
            printf '%s\n' "$2" > "$choice_file"
            mv -f "$choice_file" "$state_dir/choice"
            exit 0
          fi

          # Firefox's --private-window consumes its next argument as a URL.
          # Reject option-looking inputs before forwarding any browser arguments.
          for url in "$@"; do
            if [[ "$url" == -* ]]; then
              echo 'Expected a URL or file path, not a browser option' >&2
              exit 2
            fi
          done

          # Keep URLs as separate arguments, never shell code.
          # Unknown or stale choices fall back to the default browser.
          case "$choice" in
          ${lib.concatMapStrings (c: ''
            ${c.id})
              ${c.command}
              ;;
          '') choices}
            *)
              ${defaultChoice.command}
              ;;
          esac
        '';
      };

      mimeTypes = [
        "text/html"
        "application/xhtml+xml"
        "x-scheme-handler/http"
        "x-scheme-handler/https"
        "x-scheme-handler/about"
        "x-scheme-handler/unknown"
      ];
    in
    {
      options.dotfiles.browsers.defaultBrowser = {
        choices = lib.mkOption {
          type = lib.types.attrsOf (
            lib.types.submodule {
              options = {
                label = lib.mkOption {
                  type = lib.types.str;
                  description = "Name shown in browser pickers.";
                };
                icon = lib.mkOption {
                  type = lib.types.str;
                  description = "Path to an icon shown in browser pickers.";
                };
                private = lib.mkOption {
                  type = lib.types.bool;
                  default = false;
                  description = "Whether this choice opens private windows.";
                };
                priority = lib.mkOption {
                  type = lib.types.int;
                  description = "Position in browser pickers, lowest first. The lowest is the default.";
                };
                command = lib.mkOption {
                  type = lib.types.lines;
                  description = "Bash that opens the URLs in \"$@\".";
                };
              };
            }
          );
          default = { };
          description = "Browsers the launcher can open, keyed by the id given to `--set`.";
        };
        enable = lib.mkOption {
          type = lib.types.bool;
          readOnly = true;
          default = pkgs.stdenv.hostPlatform.isLinux && cfg.choices != { };
          description = "Whether the default-browser launcher is installed.";
        };
        package = lib.mkOption {
          type = lib.types.package;
          readOnly = true;
          default = package;
          description = "The default-browser launcher; `--set <id>` changes the browser it opens.";
        };
        orderedChoices = lib.mkOption {
          type = lib.types.listOf lib.types.attrs;
          readOnly = true;
          default = map (c: removeAttrs c [ "command" ]) choices;
          description = "Choices in priority order, with their id and without their command.";
        };
      };

      config = lib.mkIf cfg.enable {
        home.packages = [ cfg.package ];
        home.sessionVariables.BROWSER = lib.getExe cfg.package;
        xdg.mimeApps = {
          enable = true;
          defaultApplications = lib.genAttrs mimeTypes (_: [ "default-browser.desktop" ]);
        };
        xdg.desktopEntries.default-browser = {
          name = "Default Browser";
          comment = "Open links with the selected browser";
          exec = "${lib.getExe cfg.package} %u";
          icon = "web-browser";
          terminal = false;
          noDisplay = true;
          categories = [
            "Network"
            "WebBrowser"
          ];
          mimeType = mimeTypes;
        };
      };
    };
}
