{ openrgb }:
let
  inherit (builtins) concatStringsSep elemAt;
  detection_source = "DetectionManager.cpp";
  replacements = [
    [
      "bool this_device_enabled = true;"
      "bool this_device_enabled = false;"
    ]
    [
      "device_detector_default_enabled.push_back(enabled_by_default);"
      "device_detector_default_enabled.push_back(false);"
    ]
    [
      "block.enabled_by_default    = enabled_by_default;"
      "block.enabled_by_default    = false;"
    ]
    [
      "pre_detection_hooks[hook_idx]();"
      ";"
    ]
    [
      "dynamic_detectors[detector_idx]();"
      ";"
    ]
  ];
  replacement_argument =
    replacement:
    let
      original = elemAt replacement 0;
      substitute = elemAt replacement 1;
    in
    "--replace-fail '${original}' '${substitute}'";
  replacement_arguments = map replacement_argument replacements;
  substitution = concatStringsSep " " (
    [
      "substituteInPlace"
      detection_source
    ]
    ++ replacement_arguments
  );
  allowlist =
    previous:
    let
      previous_patch = previous.postPatch or "";
      previous_patches = previous.patches or [ ];
    in
    {
      patches = previous_patches ++ [ ./foreign_code/silent_device.patch ];
      postPatch = previous_patch + "\n" + substitution + "\n";
    };
in
openrgb.overrideAttrs allowlist
