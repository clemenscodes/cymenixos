{
  core,
  platform,
}:
let
  inherit (builtins)
    baseNameOf
    filter
    head
    match
    parseDrvName
    ;
  inherit (core.module_system) type;
  u2f =
    platform.tree.nodes."flavors/security/authentication/methods".adapters.u2f;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = u2f.settings;
        inherit value;
      }
    );
  stated.registrations = [
    {
      account = "alice";
      mappings = [
        "first"
        "second"
      ];
    }
  ];
  yielded = u2f.implementation {
    node = {
      services = [ "login" ];
      position = 1;
    };
    settings = stated;
    contributions = [ ];
  };
  receiver_key = contribution: contribution.receiver.key;
  receiving = key: contribution: receiver_key contribution == key;
  value_for = key: (head (filter (receiving key) yielded.contributions)).value;
  stack = value_for "flavors.(flavor).security.authentication.stack";
  devices = value_for "flavors.(flavor).hardware.devices";
  hierarchy = value_for "flavors.(flavor).base.hierarchy";
  store_name = text: head (match "/nix/store/[a-z0-9]{32}-(.*)" text);
  package_name = package: (parseDrvName (store_name "${package}")).name;
  factor = head stack.factors;
  key_file = head hierarchy.configuration_files;
in
[
  {
    name = "a u2f method without its registrations misses a field";
    outcome = errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "a registration with its account and its mappings conforms";
    outcome = errors stated;
    expectation = [ ];
  }
  {
    name = "a registration without its account misses a field";
    outcome = errors { registrations = [ { mappings = [ "first" ]; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a registration whose mappings are one text is no list";
    outcome = errors {
      registrations = [
        {
          account = "alice";
          mappings = "first";
        }
      ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "u2f contributes to the stack, the devices and the hierarchy";
    outcome = map receiver_key yielded.contributions;
    expectation = [
      "flavors.(flavor).security.authentication.stack"
      "flavors.(flavor).hardware.devices"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "the factor of u2f is of its kind and names the file of the keys";
    outcome = {
      inherit (factor) kind kinds;
    };
    expectation = {
      kind = "u2f";
      kinds.u2f.key_file = "/etc/u2f_keys";
    };
  }
  {
    name = "the factor of u2f takes the services and the position of its node";
    outcome = {
      inherit (factor) services position;
    };
    expectation = {
      services = [ "login" ];
      position = 1;
    };
  }
  {
    name = "the factor of u2f names no module of the stack";
    outcome = factor ? module;
    expectation = false;
  }
  {
    name = "u2f hands the devices the rules of libfido2";
    outcome = map baseNameOf devices.rules.files;
    expectation = [ "70-u2f.rules" ];
  }
  {
    name = "u2f places the file of the keys and asks for the group plugdev";
    outcome = {
      inherit (hierarchy) groups;
      inherit (key_file) path;
      name = store_name key_file.source;
    };
    expectation = {
      groups = [ "plugdev" ];
      path = "/etc/u2f_keys";
      name = "u2f_keys";
    };
  }
  {
    name = "u2f hands the hierarchy the package pam_u2f";
    outcome = map package_name hierarchy.programs;
    expectation = [ "pam_u2f" ];
  }
]
