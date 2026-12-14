{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (cymenixos.appearance.structures) exception;
  inherit (ports.flavors) appearance;
  inherit (structure) field option_field;
  bell = structure "terminal bell" {
    audio = option_field type.boolean;
  };
  confirmation = structure "terminal confirmation" {
    closing = option_field type.boolean;
  };
  scrollback = structure "terminal scrollback" {
    lines = option_field type.integer;
  };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    theme = type.option (type.adapter appearance.theme);
    fonts = {
      monospace = type.option (type.adapter appearance.fonts.monospace);
      symbols = type.option (type.adapter appearance.fonts.symbols);
    };
  };
  settings = structure "terminal" {
    default_terminal = structure.field (type.option type.selection) {
      default = null;
    };
    appearance = structure.field exception { default = { }; };
    bell = field bell { default = { }; };
    confirmation = field confirmation { default = { }; };
    scrollback = field scrollback { default = { }; };
  };
  interface = cymenixos.applications.structures.tool_interface;
}
