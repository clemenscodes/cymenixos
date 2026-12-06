{ packages, ... }:
let
  inherit (builtins) match;
  disk_image = packages.callPackage ../. { };
  machine = {
    generation = "/generation";
    outcome.interfaces."system.storage.disks" = {
      writer = packages.writeShellScriptBin "disk-writer" "";
      disks = [ { file = "disk.raw"; } ];
    };
  };
  stated_writing = disk_image.writing {
    inherit machine;
    disk_size = "2G";
    store_placement = "share";
    disk_passphrase = "test-passphrase";
    root_preparation = "/preparation";
    closure_roots = [ ];
    closure_room = disk_image.image_closure_room;
    report_tag = "case";
  };
in
[
  {
    name = "the writing of a stated size passes the generation, the passphrase and the preparation";
    outcome = {
      size = match ".*disk_size=2G\n.*" stated_writing.write_commands != null;
      passphrase =
        match ".*passphrase[.]txt /preparation\n.*" stated_writing.write_commands
        != null;
      generation =
        match ".*disk-writer /generation .*" stated_writing.write_commands != null;
    };
    expectation = {
      size = true;
      passphrase = true;
      generation = true;
    };
  }
]
