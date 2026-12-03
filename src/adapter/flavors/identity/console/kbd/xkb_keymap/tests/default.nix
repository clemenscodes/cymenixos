{ cymenixos, ... }:
let
  keymap = cymenixos.packages.callPackage ../. { layout = "de"; };
  second_keymap = cymenixos.packages.callPackage ../. { layout = "us"; };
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
]
