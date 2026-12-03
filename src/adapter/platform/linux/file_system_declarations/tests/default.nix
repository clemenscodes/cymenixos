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
in
[
  {
    name = "the file systems share the declarations of ext4 and btrfs";
    outcome = attrNames declarations;
    expectation = [
      "btrfs"
      "ext4"
    ];
  }
  {
    name = "btrfs alone states settings beside its receivers and its implementation";
    outcome = mapAttrs declaration_fields declarations;
    expectation = {
      btrfs = [
        "implementation"
        "receivers"
        "settings"
      ];
      ext4 = [
        "implementation"
        "receivers"
      ];
    };
  }
  {
    name = "every file system contributes to the initramfs and the hierarchy";
    outcome = mapAttrs declaration_receivers declarations;
    expectation = {
      btrfs = [
        "flavors.(flavor).startup.initramfs"
        "flavors.(flavor).base.hierarchy"
      ];
      ext4 = [
        "flavors.(flavor).startup.initramfs"
        "flavors.(flavor).base.hierarchy"
      ];
    };
  }
]
