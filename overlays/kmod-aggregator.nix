final: prev: {
  aggregateModules = modules: final.callPackage ./kmod-aggregator-fixed.nix {inherit modules;};
}
