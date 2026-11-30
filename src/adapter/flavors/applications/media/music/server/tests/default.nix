{ core, platform }:
let
  inherit (builtins) attrNames;
  inherit (core.module_system) filling type;
  server = platform.tree.ports.flavors.applications.media.music.server;
  marker_name = marker: marker.name;
  interface_errors =
    value:
    map (interface_error: interface_error.variant) (
      type.errors {
        type = server.interface;
        inherit value;
      }
    );
  interface = {
    library.directory = "Music";
    socket = "\${XDG_RUNTIME_DIR}/mpd/socket";
  };
  filled_interface = filling {
    type = server.interface;
    value = interface;
  };
  directories = server.dependencies.directories;
in
[
  {
    name = "the server of music is an option of a flavor";
    outcome = server.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the server of music needs an activation";
    outcome = server.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the server of music is a role of a user";
    outcome = map marker_name server.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the server of music requires the directories of the person";
    outcome = {
      dependencies = attrNames server.dependencies;
      inherit (directories) variant;
      port = directories.port.key;
    };
    expectation = {
      dependencies = [ "directories" ];
      variant = "adapter";
      port = "flavors.(flavor).applications.files.directories";
    };
  }
  {
    name = "a server of music states its library and its socket";
    outcome = interface_errors interface;
    expectation = [ ];
  }
  {
    name = "a server of music without its socket misses a field";
    outcome = interface_errors { library.directory = "Music"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a server of music feeds no visualizer by default";
    outcome = filled_interface.visualizer;
    expectation = null;
  }
  {
    name = "a visualizer of the server of music names its pipe";
    outcome = interface_errors (interface // { visualizer = { }; });
    expectation = [ "field_absence" ];
  }
]
