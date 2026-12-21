{ config, lib, pkgs, ... }:
let
  # Set by the default-browser feature, which may not be imported.
  defaultBrowser = config.dotfiles.browsers.defaultBrowser or { enable = false; };
  choices = defaultBrowser.orderedChoices;

  luaChoices = lib.concatMapStrings (c: ''
    { id = "${c.id}", label = "${c.label}", icon = "${c.icon}"${lib.optionalString (c.private or false) ", private = true"} },
  '') choices;
  common = pkgs.replaceVars ./common.luau {
    browserCommand = lib.getExe defaultBrowser.package;
    choices = luaChoices;
  };
  plugin = pkgs.runCommand "noctalia-browser-selector" { } ''
    mkdir -p "$out"
    cp ${./plugin.toml} "$out/plugin.toml"
    cp ${./widget.luau} "$out/widget.luau"
    cp ${./panel.luau} "$out/panel.luau"
    cp ${common} "$out/common.luau"
    ${lib.concatMapStrings (icon: "test -f ${icon}\n") (lib.unique (map (c: c.icon) choices))}
    ${config.programs.noctalia.package}/bin/noctalia plugins lint "$out"
  '';
in
{
  config = lib.mkIf defaultBrowser.enable {
    xdg.dataFile."noctalia/plugins/browser-selector".source = plugin;
    programs.noctalia.settings = {
      plugins.enabled = [ "dotfiles/browser-selector" ];
      widget.browser.type = "dotfiles/browser-selector:browser";
      bar.default.end = lib.mkBefore [ "browser" ];
    };
  };
}
