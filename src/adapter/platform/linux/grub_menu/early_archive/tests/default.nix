{ core }:
let
  inherit (builtins)
    concatStringsSep
    elem
    foldl'
    head
    match
    ;
  inherit (core) process storage;
  lib = {
    concatMapStrings =
      function: elements: concatStringsSep "" (map function elements);
    optionals = condition: elements: if condition then elements else [ ];
    unique =
      elements:
      let
        keep = kept: element: if elem element kept then kept else kept ++ [ element ];
      in
      foldl' keep [ ] elements;
  };
  early_archive = import ../. {
    inherit process storage;
    packages = {
      inherit lib;
      coreutils = "/coreutils";
      libarchive = "/libarchive";
      writeShellApplication = program: "/${program.name}\n${program.text}";
    };
  };
  outcome =
    early_files:
    early_archive {
      inherit early_files;
      boot_directory = "/boot/cymenixos";
      menu_location = path: path;
    };
  resumption = {
    path = "/swap/resumption";
    source = "/var/lib/swap/resumption";
  };
  key = {
    path = "/luks.key";
    source = "/persist/luks.key";
  };
  neighbour = {
    path = "/swap/other";
    source = "/var/lib/swap/other";
  };
  stated = outcome [
    resumption
    key
    neighbour
  ];
  writer_presence = pattern: match pattern stated.writer != null;
in
[
  {
    name = "the archive of the early files is a file in the boot directory";
    outcome = {
      inherit (outcome [ ]) menu_archive path;
    };
    expectation = {
      menu_archive = "/boot/cymenixos/early_files/initramfs.cpio";
      path = "/boot/cymenixos/early_files/initramfs.cpio";
    };
  }
  {
    name = "the menu names the archive by the location the menu reads";
    outcome =
      (early_archive {
        early_files = [ ];
        boot_directory = "/boot/cymenixos";
        menu_location = path: "(hd0)${path}";
      }).menu_archive;
    expectation = "(hd0)/boot/cymenixos/early_files/initramfs.cpio";
  }
  {
    name = "without early files no step packs an archive and no writer exists";
    outcome = {
      inherit (outcome [ ]) steps writer;
    };
    expectation = {
      steps = [ ];
      writer = null;
    };
  }
  {
    name = "the transition runs the writer once with the root of the machine";
    outcome =
      let
        step = head stated.steps;
      in
      {
        inherit (step) name predecessors;
        inherit (step.invocation) program;
        arguments = map (argument: argument.text) step.invocation.arguments;
      };
    expectation = {
      name = "early_archive";
      predecessors = [ "activation" ];
      program = stated.writer;
      arguments = [ "" ];
    };
  }
  {
    name = "the writer names every ancestor once and every file by its path and its source";
    outcome = {
      directories = writer_presence ".*echo '[.]/swap type=dir uid=0 gid=0 mode=0755'\n.*";
      files = writer_presence (
        ".*swap/resumption /var/lib/swap/resumption\n"
        + "luks.key /persist/luks.key\n"
        + "swap/other /var/lib/swap/other\nFILES.*"
      );
    };
    expectation = {
      directories = true;
      files = true;
    };
  }
  {
    name = "the writer leaves out a file whose source does not exist yet";
    outcome = writer_presence ''.*if \[ -e "\$root\$source" ]; then.*'';
    expectation = true;
  }
  {
    name = "the writer packs a draft in the format newc and moves it over the archive";
    outcome = writer_presence (
      ''.*bsdtar --create --format=newc --file="\$draft".*''
      + ''mv --force "\$draft" "\$archive".*''
    );
    expectation = true;
  }
]
