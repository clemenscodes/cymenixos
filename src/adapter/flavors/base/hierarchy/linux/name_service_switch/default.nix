{ unique }:
host_sources:
let
  inherit (builtins) concatStringsSep;
  ordered_sources = [ "files" ] ++ unique host_sources ++ [ "dns" ];
in
''
  passwd: files
  group: files
  shadow: files
  sudoers: files
  hosts: ${concatStringsSep " " ordered_sources}
  networks: files
  ethers: files
  services: files
  protocols: files
  rpc: files
''
