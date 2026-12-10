{
  closureInfo,
  generation,
  stdenvNoCC,
}:
let
  closure = closureInfo { rootPaths = [ generation ]; };
in
stdenvNoCC.mkDerivation {
  name = "nixos-paths";
  dontUnpack = true;
  buildPhase = ''
    report_file="$PWD/report"
    : > "$report_file"
    while IFS= read -r store_path; do
      if grep --recursive --files-with-matches --text --quiet \
        --extended-regexp '/run/(current-system|opengl-driver|wrappers|booted-system)' \
        "$store_path"; then
        printf '%s\n' "''${store_path#/nix/store/*-}" >> "$report_file"
      fi
    done < ${closure}/store-paths
    sort --unique "$report_file" --output "$report_file"
    while IFS= read -r package_name; do
      echo "nixos-paths: $package_name names a path of NixOS"
    done < "$report_file"
    echo "nixos-paths: $(wc --lines < "$report_file") packages name a path of NixOS"
  '';
  installPhase = ''
    install -D --mode=0644 "$report_file" "$out"
  '';
}
