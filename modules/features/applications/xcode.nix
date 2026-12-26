{
  flake.features.xcode.darwin = {
    homebrew.masApps."Xcode" = 497799835;
    homebrew.brews = [ "cocoapods" ];
  };
}
