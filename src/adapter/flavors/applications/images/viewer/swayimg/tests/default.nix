{ cymenixos, platform }:
let
  inherit (cymenixos) type;
  inherit (builtins) head length;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) instance program_names entry_paths;
  swayimg =
    cymenixos.tree.nodes."flavors/applications/images/viewer".adapters.swayimg;
  viewer = instance {
    applications.images.viewer.adapter = [ "swayimg" ];
    key = "images.viewer.adapters.swayimg";
  };
  inherit (viewer) contributions;
  inherit (viewer.interface) application;
  receiver_path = record: record.receiver_path;
  settings_errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = swayimg.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a flavor with swayimg as the viewer of images assembles";
    outcome = viewer.errors;
    expectation = [ ];
  }
  {
    name = "swayimg fills the home of its user and nothing else";
    outcome = map receiver_path viewer.records;
    expectation = [ [ "preferences" ] ];
  }
  {
    name = "swayimg installs its program for its user";
    outcome = program_names contributions;
    expectation = [ "swayimg" ];
  }
  {
    name = "swayimg places its configuration and its desktop entry in the home";
    outcome = entry_paths "files" contributions;
    expectation = [
      ".config/swayimg/init.lua"
      ".local/share/applications/swayimg.desktop"
    ];
  }
  {
    name = "swayimg starts from its own desktop entry";
    outcome = {
      inherit (application) command desktop_entry;
    };
    expectation = {
      command = "swayimg";
      desktop_entry = "swayimg.desktop";
    };
  }
  {
    name = "swayimg opens thirteen media types of images, JPEG first";
    outcome = {
      first_type = head application.media_types;
      count = length application.media_types;
    };
    expectation = {
      first_type = "image/jpeg";
      count = 13;
    };
  }
  {
    name = "the package of swayimg is a derivation, never a text";
    outcome = settings_errors { package = "swayimg"; };
    expectation = [ "type_mismatch" ];
  }
]
