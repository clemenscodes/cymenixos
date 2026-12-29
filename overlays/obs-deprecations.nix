final: prev: {
  obs-studio-plugins =
    prev.obs-studio-plugins
    // prev.lib.genAttrs [
      "obs-move-transition"
      "obs-replay-source"
      "obs-shaderfilter"
      "obs-source-switcher"
    ] (
      name:
        prev.obs-studio-plugins.${name}.overrideAttrs (old: {
          env =
            (old.env or {})
            // {
              NIX_CFLAGS_COMPILE = (old.env.NIX_CFLAGS_COMPILE or "") + " -Wno-error=deprecated-declarations";
            };
        })
    )
    // prev.lib.genAttrs [
      "obs-noise"
      "obs-advanced-masks"
      "obs-stroke-glow-shadow"
      "obs-retro-effects"
    ] (
      name:
        prev.obs-studio-plugins.${name}.overrideAttrs (old: {
          env =
            (old.env or {})
            // {
              NIX_CFLAGS_COMPILE = (old.env.NIX_CFLAGS_COMPILE or "") + " -Wno-error=discarded-qualifiers";
            };
        })
    );
}
