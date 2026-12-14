{
  lib,
  lndir,
  stdenvNoCC,
  drivers,
}:
let
  inherit (lib) escapeShellArgs;
  vendor_directories = [
    "glvnd/egl_vendor.d"
    "egl/egl_external_platform.d"
    "vulkan/icd.d"
    "vulkan/implicit_layer.d"
    "vulkan/explicit_layer.d"
  ];
in
stdenvNoCC.mkDerivation {
  name = "i686-drivers";
  dontUnpack = true;
  nativeBuildInputs = [ lndir ];
  installPhase = ''
    driver_paths=(${escapeShellArgs (map toString drivers)})
    vendor_directories=(${escapeShellArgs vendor_directories})
    mkdir --parents "$out/lib32"
    for driver_path in "''${driver_paths[@]}"; do
      if [ -d "$driver_path/lib" ]; then
        lndir -silent "$driver_path/lib" "$out/lib32"
      fi
      for vendor_directory in "''${vendor_directories[@]}"; do
        vendor_source="$driver_path/share/$vendor_directory"
        if [ -d "$vendor_source" ]; then
          mkdir --parents "$out/share/$vendor_directory"
          for vendor_file in "$vendor_source"/*.json; do
            if [ -e "$vendor_file" ]; then
              vendor_name="$(basename "$vendor_file" .json)"
              if [[ "$vendor_name" != *i686* ]]; then
                vendor_name="$vendor_name.i686"
              fi
              vendor_target="$out/share/$vendor_directory/$vendor_name.json"
              ln --symbolic "$vendor_file" "$vendor_target"
            fi
          done
        fi
      done
    done
  '';
}
