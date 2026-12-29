final: prev: {
  hyprland = prev.hyprland.override {
    glaze = prev.glaze.overrideAttrs (_old: rec {
      version = "7.2.0";
      src = final.fetchFromGitHub {
        owner = "stephenberry";
        repo = "glaze";
        tag = "v${version}";
        hash = "sha256-f3NVRi3SXKo42hn0WCw7JsOK3EkdOVJIcuzhPorKjFY=";
      };
      patches = [ ];
    });
  };
}
