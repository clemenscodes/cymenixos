{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    hashString
    substring
    ;
  identifier_digest =
    words: hashString "sha256" (concatStringsSep " " ([ "cymenixos" ] ++ words));
  guid_text =
    digest:
    let
      part = start: count: substring start count digest;
    in
    "${part 0 8}-${part 8 4}-4${part 13 3}-8${part 17 3}-${part 20 12}";
  partition_identifier =
    {
      serial,
      pool,
      partition,
    }:
    guid_text (identifier_digest [
      "partition"
      serial
      pool
      partition
    ]);
  disk_identifier =
    { serial, pool }:
    guid_text (identifier_digest [
      "disk"
      serial
      pool
    ]);
  disk_signature =
    { serial, pool }:
    substring 0 8 (identifier_digest [
      "signature"
      serial
      pool
    ]);
in
cymenixos.family {
  partition = partition_identifier;
  disk = disk_identifier;
  signature = disk_signature;
}
