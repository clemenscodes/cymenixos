{ cymenixos, ... }:
let
  capture = cymenixos.tree.nodes."flavors/session/desktop/capture";
in
[
  {
    name = "the capture is a scope of the desktop and no port";
    outcome = {
      inherit (capture) variant key;
    };
    expectation = {
      variant = "scope";
      key = "flavors.(flavor).session.desktop.capture";
    };
  }
  {
    name = "the capture contains its colors, its recording and its screenshots";
    outcome = capture.children;
    expectation = [
      "colors"
      "recording"
      "screenshots"
    ];
  }
]
