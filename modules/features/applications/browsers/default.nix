{ self, ... }: {
  flake.features.browsers = {
    darwin.imports = [
      self.features.velja.darwin
      self.features.firefox.darwin
      self.features.chromium.darwin
    ];
    homeManager.imports = [
      self.features.default-browser.homeManager
      self.features.firefox.homeManager
      self.features.chromium.homeManager
    ];
  };
}
