{ stdenvNoCC, configuration_source }:
stdenvNoCC.mkDerivation {
  name = "w541-configuration";
  buildCommand = ''
    grep --invert-match '^CONFIG_CBFS_SIZE=' ${configuration_source} > "$out"
    echo 'CONFIG_CBFS_SIZE=0xbdf000' >> "$out"
  '';
}
