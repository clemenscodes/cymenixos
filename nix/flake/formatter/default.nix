{ nixfmt-tree }:
nixfmt-tree.override {
  settings.formatter.nixfmt = {
    options = [ "--width=80" ];
    excludes = [
      "modules/**"
      "overlays/**"
      "**/foreign_code/**"
    ];
  };
}
