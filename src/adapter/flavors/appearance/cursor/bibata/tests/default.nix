{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree) nodes;
  inherit (builtins) head;
  bibata = nodes."flavors/appearance/cursor".adapters.bibata;
  error_variant = stated_error: stated_error.variant;
  settings_errors =
    value:
    map error_variant (
      type.errors {
        type = bibata.settings;
        inherit value;
      }
    );
  filled_settings =
    value:
    filling {
      type = bibata.settings;
      inherit value;
    };
  outcome =
    size: value:
    bibata.implementation {
      node = { inherit size; };
      settings = filled_settings value;
    };
  home = size: value: head (outcome size value).interface.realization.home;
  home_structure = cymenixos.linux.structures.channels.home;
  entry_path = entry: entry.path;
  link_paths = value: map entry_path (home 16 value).links;
  ice_variables = (home 24 { name = "Bibata-Modern-Ice"; }).session.variables;
  cursor_flavor.appearance.cursor = {
    adapter = "bibata";
    size = 24;
  };
  cursor_instance =
    arguments:
    fixture.instance (
      {
        flavor = cursor_flavor;
        scope = "appearance";
        key = "cursor";
      }
      // arguments
    );
  larger_cursor.appearance.cursor.size = 32;
  preferred_size =
    user:
    (cursor_instance {
      alice = larger_cursor;
      inherit user;
    }).interface.size;
in
[
  {
    name = "bibata names the modern classic cursor by default";
    outcome = (filled_settings { }).name;
    expectation = "Bibata-Modern-Classic";
  }
  {
    name = "the package of bibata is a derivation, never a text";
    outcome = settings_errors { package = "bibata"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "bibata states the name of its theme and the size of the port";
    outcome = removeAttrs (outcome 32 { }).interface [
      "package"
      "session_variables"
      "realization"
    ];
    expectation = {
      name = "Bibata-Modern-Classic";
      size = 32;
    };
  }
  {
    name = "bibata offers the variables of the session that name its theme and size";
    outcome = (outcome 32 { }).interface.session_variables;
    expectation = [
      {
        name = "XCURSOR_THEME";
        value = "Bibata-Modern-Classic";
        separator = null;
      }
      {
        name = "XCURSOR_SIZE";
        value = "32";
        separator = null;
      }
    ];
  }
  {
    name = "bibata offers the package of its theme";
    outcome = (builtins.parseDrvName (outcome 16 { }).interface.package.name).name;
    expectation = "bibata-cursors";
  }
  {
    name = "the interface of bibata conforms to the port of the cursor";
    outcome = type.errors {
      type = bibata.port.interface;
      value = removeAttrs (outcome 16 { }).interface [ "realization" ];
    };
    expectation = [ ];
  }
  {
    name = "the theme default of the home inherits the cursor";
    outcome = map entry_path (home 16 { }).files;
    expectation = [
      ".icons/default/index.theme"
      ".local/share/icons/default/index.theme"
    ];
  }
  {
    name = "the name of the cursor names its links";
    outcome = link_paths { name = "Bibata-Modern-Ice"; };
    expectation = [
      ".icons/Bibata-Modern-Ice"
      ".local/share/icons/Bibata-Modern-Ice"
    ];
  }
  {
    name = "the name and the size of the cursor are variables of the session";
    outcome = ice_variables;
    expectation = [
      {
        name = "XCURSOR_THEME";
        value = "Bibata-Modern-Ice";
        separator = null;
      }
      {
        name = "XCURSOR_SIZE";
        value = "24";
        separator = null;
      }
    ];
  }
  {
    name = "the realization of bibata in the channel home conforms to the home of its user";
    outcome = type.errors {
      type = home_structure;
      value = home 16 { };
    };
    expectation = [ ];
  }
  {
    name = "a machine with bibata as the cursor of alice and bob assembles";
    outcome = (cursor_instance { }).errors;
    expectation = [ ];
  }
  {
    name = "the size alice prefers wins, and bob retains that of the flavor";
    outcome = {
      alice = preferred_size "alice";
      bob = preferred_size "bob";
    };
    expectation = {
      alice = 32;
      bob = 24;
    };
  }
]
