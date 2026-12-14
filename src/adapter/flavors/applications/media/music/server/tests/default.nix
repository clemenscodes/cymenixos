{ cymenixos }:
let
  inherit (cymenixos) filling type;
  inherit (builtins) attrNames;
  inherit (cymenixos.tree.ports.flavors.applications.media.music) server;
  marker_name = marker: marker.name;
  default_errors =
    value:
    map (collection_error: collection_error.variant) (
      type.errors {
        type = server.settings;
        inherit value;
      }
    );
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
  mpd =
    cymenixos.tree.nodes."flavors/applications/media/music/server".adapters.mpd;
  inherit (mpd.dependencies) directories;
in
[
  {
    name = "the server of music is an option of a flavor";
    outcome = server.adapters.name;
    expectation = "list";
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
    name = "mpd requires the directories of the account, which the port leaves optional";
    outcome = {
      dependencies = attrNames server.dependencies;
      inherit (directories) variant;
      port = directories.port.key;
    };
    expectation = {
      dependencies = [
        "audio"
        "discovery"
      ];
      variant = "adapter";
      port = "flavors.(flavor).applications.files.directories";
    };
  }
  {
    name = "the server of music reads the audio server and the discovery of the machine";
    outcome = {
      audio = server.dependencies.audio.element.port.key;
      discovery = server.dependencies.discovery.element.port.key;
    };
    expectation = {
      audio = "flavors.(flavor).audio.server";
      discovery = "flavors.(flavor).network.names.discovery";
    };
  }
  {
    name = "every server of music is one of a list of adapters";
    outcome = server.adapters.name;
    expectation = "list";
  }
  {
    name = "the servers of music name no default server by default";
    outcome =
      (filling {
        type = server.settings;
        value = { };
      }).default_server;
    expectation = null;
  }
  {
    name = "the default server of music names an adapter the node selects";
    outcome = default_errors { default_server = "mpd"; };
    expectation = [ ];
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
    name = "the interface of a server of music names no visualizer";
    outcome = filled_interface ? visualizer;
    expectation = false;
  }
]
