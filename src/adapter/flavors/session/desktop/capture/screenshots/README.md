# Screenshots

The port `flavors.(flavor).session.desktop.capture.screenshots`, an `Option` of a list of adapters:
every program that takes a picture of the screen, side by side, each bound to keys of the desktop,
which its node selects by name in `adapter`, such as `adapter = [ "grim" ];`. Every one of them
requires the directories of the person, `flavors.(flavor).applications.files.directories`, so a
screenshot lands in the directory of the screenshots the person names.
