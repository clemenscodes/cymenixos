_:
let
  inherit (builtins) concatStringsSep;
  package = import ../. {
    openrgb.overrideAttrs = override: override { postPatch = "patchShebangs ."; };
  };
  replacement =
    original: substitute: "--replace-fail '${original}' '${substitute}'";
  block_default = "block.enabled_by_default    =";
  detector_default = "device_detector_default_enabled.push_back";
  substitution = concatStringsSep " " [
    "substituteInPlace DetectionManager.cpp"
    (replacement "bool this_device_enabled = true;" "bool this_device_enabled = false;")
    (replacement "${detector_default}(enabled_by_default);" "${detector_default}(false);")
    (replacement "${block_default} enabled_by_default;" "${block_default} false;")
    (replacement "pre_detection_hooks[hook_idx]();" ";")
    (replacement "dynamic_detectors[detector_idx]();" ";")
  ];
in
[
  {
    name = "the package disables every detector and retains the patch of nixpkgs before it";
    outcome = package.postPatch;
    expectation = "patchShebangs .\n${substitution}\n";
  }
]
