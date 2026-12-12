{ cymenixos, ... }:
let
  inherit (builtins) match;
  keymap = cymenixos.packages.callPackage ../. { layout = "de"; };
  second_keymap = cymenixos.packages.callPackage ../. { layout = "us"; };
  described_keymap = cymenixos.packages.callPackage ../. {
    layout = "de";
    model = "pc105";
    variant = "nodeadkeys";
    options = [
      "ctrl:nocaps"
      "terminate:ctrl_alt_bksp"
    ];
  };
  command_presence =
    stated_keymap: pattern:
    match ".*${pattern}.*" stated_keymap.buildCommand != null;
in
[
  {
    name = "the keymap of xkb is named for the console";
    outcome = keymap.name;
    expectation = "xkb-console-keymap";
  }
  {
    name = "the keymap of xkb passes its layout to the translation";
    outcome = keymap.layout;
    expectation = "de";
  }
  {
    name = "another layout yields another keymap";
    outcome = keymap.drvPath == second_keymap.drvPath;
    expectation = false;
  }
  {
    name = "the keymap of xkb is built where it is needed";
    outcome = keymap.preferLocalBuild;
    expectation = true;
  }
  {
    name = "a layout alone leaves the model, the variant and the options to ckbcomp";
    outcome = map (command_presence keymap) [
      "-model"
      "-variant"
      "-option"
    ];
    expectation = [
      false
      false
      false
    ];
  }
  {
    name = "a stated model, variant and options reach ckbcomp";
    outcome = map (command_presence described_keymap) [
      "-model '?pc105'?"
      "-layout '?de'?"
      "-variant '?nodeadkeys'?"
      "-option '?ctrl:nocaps,terminate:ctrl_alt_bksp'?"
    ];
    expectation = [
      true
      true
      true
      true
    ];
  }
]
