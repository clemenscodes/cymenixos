{ cymenixos, ... }:
let
  lock = cymenixos.tree.nodes."flavors/session/desktop/lock";
in
[
  {
    name = "the lock is a scope of the desktop and no port";
    outcome = {
      inherit (lock) variant key;
    };
    expectation = {
      variant = "scope";
      key = "flavors.(flavor).session.desktop.lock";
    };
  }
  {
    name = "the lock contains its idle timer and its screen";
    outcome = lock.children;
    expectation = [
      "idle"
      "screen"
    ];
  }
]
