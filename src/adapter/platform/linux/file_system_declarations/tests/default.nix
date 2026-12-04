{ cymenixos }:
let
  inherit (builtins) attrNames mapAttrs;
  declarations = import ../. {
    cymenixos = cymenixos // {
      packages = { };
    };
  };
  receiver_key = receiver: receiver.key;
  declaration_fields = _: attrNames;
  declaration_receivers = _: declaration: map receiver_key declaration.receivers;
  receiver_keys = [
    "flavors.(flavor).startup.initramfs"
    "flavors.(flavor).base.hierarchy"
  ];
  plain_fields = [
    "implementation"
    "receivers"
  ];
in
[
  {
    name = "the file systems share the declarations of ext4, btrfs, vfat and zfs";
    outcome = attrNames declarations;
    expectation = [
      "btrfs"
      "ext4"
      "vfat"
      "zfs"
    ];
  }
  {
    name = "btrfs and zfs alone state settings beside their receivers and their implementation";
    outcome = mapAttrs declaration_fields declarations;
    expectation = {
      btrfs = plain_fields ++ [ "settings" ];
      ext4 = plain_fields;
      vfat = plain_fields;
      zfs = plain_fields ++ [ "settings" ];
    };
  }
  {
    name = "every file system contributes to the initramfs and the hierarchy";
    outcome = mapAttrs declaration_receivers declarations;
    expectation = {
      btrfs = receiver_keys;
      ext4 = receiver_keys;
      vfat = receiver_keys;
      zfs = receiver_keys;
    };
  }
]
