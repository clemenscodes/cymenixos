{ core }:
let
  inherit (builtins)
    concatStringsSep
    elem
    elemAt
    foldl'
    head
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
      writeText = name: text: "${name}\n${text}";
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
  step_record = step: {
    inherit (step) name predecessors;
    inherit (step.invocation) program;
    arguments = map (argument: argument.text) step.invocation.arguments;
  };
  stated = outcome [
    resumption
    key
    neighbour
  ];
in
[
  {
    name = "the archive of the early files is a file in the boot directory";
    outcome = (outcome [ ]).menu_archive;
    expectation = "/boot/cymenixos/early_files/initramfs.cpio";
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
    name = "without early files no step packs an archive";
    outcome = (outcome [ ]).steps;
    expectation = [ ];
  }
  {
    name = "the archive is packed in three steps, one after the other";
    outcome = map (step: {
      inherit (step) name predecessors;
    }) stated.steps;
    expectation = [
      {
        name = "early_directory";
        predecessors = [ "activation" ];
      }
      {
        name = "early_archive";
        predecessors = [ "early_directory" ];
      }
      {
        name = "early_archive_placement";
        predecessors = [ "early_archive" ];
      }
    ];
  }
  {
    name = "the directory of the archive is readable by root alone";
    outcome = step_record (head stated.steps);
    expectation = {
      name = "early_directory";
      predecessors = [ "activation" ];
      program = "/coreutils/bin/install";
      arguments = [
        "--directory"
        "--mode=0700"
        "/boot/cymenixos/early_files"
      ];
    };
  }
  {
    name = "the archive is written as a draft in the format newc from a list";
    outcome = (step_record (elemAt stated.steps 1)).program;
    expectation = "/libarchive/bin/bsdtar";
  }
  {
    name = "the list names every ancestor once and every file at its path";
    outcome = (step_record (elemAt stated.steps 1)).arguments;
    expectation = [
      "--create"
      "--format=newc"
      "--file=/boot/cymenixos/early_files/initramfs.cpio.cymenixos-draft"
      (concatStringsSep "\n" [
        "@initramfs-early-files.mtree"
        "#mtree"
        "./swap type=dir uid=0 gid=0 mode=0755"
        "./swap/resumption type=file uid=0 gid=0 mode=0400 contents=/var/lib/swap/resumption"
        "./luks.key type=file uid=0 gid=0 mode=0400 contents=/persist/luks.key"
        "./swap/other type=file uid=0 gid=0 mode=0400 contents=/var/lib/swap/other"
        ""
      ])
    ];
  }
  {
    name = "the draft replaces the archive in one move";
    outcome = step_record (elemAt stated.steps 2);
    expectation = {
      name = "early_archive_placement";
      predecessors = [ "early_archive" ];
      program = "/coreutils/bin/mv";
      arguments = [
        "--force"
        "/boot/cymenixos/early_files/initramfs.cpio.cymenixos-draft"
        "/boot/cymenixos/early_files/initramfs.cpio"
      ];
    };
  }
]
