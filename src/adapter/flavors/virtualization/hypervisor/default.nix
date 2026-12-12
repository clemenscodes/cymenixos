{ cymenixos, ... }:
let
  inherit (builtins)
    concatMap
    elemAt
    genList
    length
    match
    ;
  inherit (cymenixos)
    authority
    cardinality
    cost
    error
    port
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (cymenixos.process.structures) invocation;
  authorities = type.enumeration [
    "account"
    "machine"
  ];
  offer_states = type.enumeration [
    "presence"
    "absence"
  ];
  guests = structure "hypervisor guests" {
    trusted_platform_module = field offer_states { default = "presence"; };
    directory_sharing = field offer_states { default = "presence"; };
    device_redirection = field offer_states { default = "presence"; };
  };
  address_pattern = "[0-9a-f]{4}:[0-9a-f]{2}:[0-9a-f]{2}[.][0-7]";
  placements =
    entries:
    let
      placement = index: {
        inherit index;
        entry = elemAt entries index;
      };
    in
    genList placement (length entries);
  device_errors =
    path: placement:
    let
      address = placement.entry;
      address_conformity = match address_pattern address != null;
      address_error = error.mismatch.type {
        path = path ++ [
          "devices"
          placement.index
        ];
        expectation = "the bus address of a device, such as 0000:03:00.0";
        finding = "the text ${address}";
      };
    in
    if address_conformity then [ ] else [ address_error ];
  argument_errors =
    path: moment: placement:
    let
      argument_error = error.mismatch.type {
        path = path ++ [
          moment
          "arguments"
          placement.index
        ];
        expectation = "a text";
        finding = "a parameter of the kernel";
      };
    in
    if placement.entry.variant == "text" then [ ] else [ argument_error ];
  moment_errors =
    path: value: moment:
    let
      moment_invocation = value.${moment} or null;
      arguments = moment_invocation.arguments or [ ];
    in
    concatMap (argument_errors path moment) (placements arguments);
  hook_errors =
    { value, path, ... }:
    let
      devices = value.devices or [ ];
      moments = [
        "start"
        "stop"
      ];
    in
    concatMap (device_errors path) (placements devices)
    ++ concatMap (moment_errors path value) moments;
  start_modes = type.enumeration [
    "automation"
    "manual_control"
  ];
  gateway = structure "hypervisor network gateway" {
    address = field type.text { };
    prefix = field type.integer { };
  };
  leases = structure "hypervisor network leases" {
    first = field type.text { };
    last = field type.text { };
  };
  network = structure "hypervisor network" {
    bridge = field type.text { };
    gateway = field gateway { };
    leases = field (type.option leases) { default = null; };
    start = field start_modes { default = "automation"; };
  };
  default_networks.default = {
    bridge = "virbr0";
    start = "automation";
    gateway = {
      address = "192.168.122.1";
      prefix = 24;
    };
    leases = {
      first = "192.168.122.2";
      last = "192.168.122.254";
    };
  };
  hook = structure.specification (structure "hypervisor hook" {
    name = field type.text { };
    devices = list_field type.text;
    start = field (type.option invocation) { default = null; };
    stop = field (type.option invocation) { default = null; };
  }) { errors = hook_errors; };
in
port {
  adapters = cardinality.list;
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure "hypervisor" {
    authority = field authorities { default = "account"; };
    guests = field guests { default = { }; };
    networks = field (type.map network) { default = default_networks; };
  };
  reception.structure = structure "hypervisor work" {
    hooks = list_field hook;
  };
}
