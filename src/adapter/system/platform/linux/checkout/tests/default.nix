{ cymenixos, packages }:
let
  inherit (builtins) concatStringsSep match;
  inherit (cymenixos) filling;
  stated_invocation = cymenixos.linux.checkout {
    inherit packages;
    target = "/home/alice/.local/src/machine";
    source = "/nix/store/0000000000000000000000000000000-source";
  };
  invocation = filling {
    type = cymenixos.process.structures.invocation;
    value = stated_invocation;
  };
  argument_text = argument: argument.text;
  program = packages.callPackage ../program { };
  text_presence = pattern: match ".*${pattern}.*" program.text != null;
  copy_pattern = "cp --recursive \"[$]source_path\" \"[$]temporary_tree\"\n";
  seeded_pattern = "echo \"checkout: seeded [$]target_path from [$]source_path\"\n";
  missing_pattern = "echo \"error: checkout: no source [$]source_path\" >&2\n";
  rename_pattern = concatStringsSep " " [
    "mv --no-target-directory"
    "\"[$]temporary_tree\" \"[$]target_path\"\n"
  ];
in
[
  {
    name = "the checkout is an invocation with the target before the source";
    outcome = map argument_text invocation.arguments;
    expectation = [
      "/home/alice/.local/src/machine"
      "/nix/store/0000000000000000000000000000000-source"
    ];
  }
  {
    name = "the checkout runs the program checkout";
    outcome = match "/nix/store/[a-z0-9]+-checkout/bin/checkout" invocation.program;
    expectation = [ ];
  }
  {
    name = "the program copies only where nothing exists at the target";
    outcome = text_presence "if [[] ! -e \"[$]target_path\" []]; then\n";
    expectation = true;
  }
  {
    name = "the program copies beside the target and renames the copy over it";
    outcome = {
      copy = text_presence copy_pattern;
      rename = text_presence rename_pattern;
    };
    expectation = {
      copy = true;
      rename = true;
    };
  }
  {
    name = "the copy is writable for the account and retains no mode of the store read only";
    outcome = text_presence "chmod --recursive u[+]w \"[$]temporary_tree\"\n";
    expectation = true;
  }
  {
    name = "the program logs a seeded checkout and refuses a missing source";
    outcome = {
      seeded = text_presence seeded_pattern;
      missing = text_presence missing_pattern;
    };
    expectation = {
      seeded = true;
      missing = true;
    };
  }
]
