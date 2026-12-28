{
  closureInfo,
  generation,
  stdenvNoCC,
}:
let
  closure = closureInfo { rootPaths = [ generation ]; };
in
stdenvNoCC.mkDerivation {
  name = "systemd";
  dontUnpack = true;
  buildPhase = ''
    refusal_count=0
    while IFS= read -r store_path; do
      package_name="''${store_path#/nix/store/*-}"
      case "$package_name" in
      *systemd*)
        echo "error: systemd: the closure contains $package_name" >&2
        refusal_count=$((refusal_count + 1))
        ;;
      esac
      for unit_directory in "$store_path/lib/systemd" "$store_path/etc/systemd"; do
        if [ -d "$unit_directory" ] &&
          find "$unit_directory" -name '*.service' -print -quit | grep --quiet .; then
          unit_location="''${unit_directory#"$store_path"/}"
          echo "error: systemd: $package_name brings units in $unit_location" >&2
          refusal_count=$((refusal_count + 1))
        fi
      done
    done < ${closure}/store-paths
    if [ "$refusal_count" -ne 0 ]; then
      exit 1
    fi
    echo "systemd: no package of systemd and no unit in the closure"
  '';
  installPhase = ''
    touch "$out"
  '';
}
