{ core }:
let
  inherit (core) authority composition;
  inherit (core.module_system)
    cardinality
    cost
    port
    tree
    ;
  directory = declaration: children: {
    inherit declaration children;
    description = null;
  };
  scope = directory null;
  machine_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.migration;
    markers = [ authority.machine_marker ];
  };
  account_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.activation;
    markers = [ authority.account_marker ];
  };
  bare_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.activation;
  };
  preferences_port = port {
    adapters = cardinality.multiple "user";
    adapter_cost = cost.activation;
    markers = [ authority.account_marker ];
    binding = {
      port = checked_tree.ports.flavors;
      marker = authority.account_marker;
    };
  };
  checked_tree = tree (scope {
    system = scope { bootloader = directory machine_port { }; };
    flavors =
      directory
        (port {
          adapters = cardinality.multiple "flavor";
          adapter_cost = cost.reboot;
          markers = [ authority.machine_marker ];
        })
        {
          stray = directory bare_port { };
          startup = scope { kernel = directory machine_port { }; };
          applications = scope {
            terminal = directory account_port {
              theme = directory machine_port { };
            };
          };
          display = scope {
            fonts = directory machine_port {
              monospace = directory account_port { };
            };
          };
        };
    preferences = directory preferences_port {
      bootloader = directory machine_port { };
    };
  });
  double_tree = tree (scope {
    flavors =
      directory
        (port {
          adapters = cardinality.multiple "flavor";
          adapter_cost = cost.reboot;
          markers = [ authority.machine_marker ];
        })
        {
          applications = scope {
            terminal = directory (port {
              adapters = cardinality.optional;
              adapter_cost = cost.activation;
              markers = [
                authority.machine_marker
                authority.account_marker
              ];
            }) { };
          };
        };
    preferences = directory (
      preferences_port
      // {
        binding = {
          port = double_tree.ports.flavors;
          marker = authority.account_marker;
        };
      }
    ) { };
  });
  error_variant = stated_error: {
    inherit (stated_error) variant key;
    expectation = stated_error.expectation or null;
    finding = stated_error.finding or null;
  };
in
[
  {
    name =
      "a port of the machine below the preferences or below a role, "
      + "and a role below a port of the machine, are authority mismatches, "
      + "and a port without a marker is an authority absence";
    outcome = map error_variant (composition checked_tree).errors;
    expectation = [
      {
        variant = "authority_mismatch";
        key = "flavors.(flavor).applications.terminal.theme";
        expectation = "an account";
        finding = "the machine";
      }
      {
        variant = "authority_mismatch";
        key = "flavors.(flavor).display.fonts.monospace";
        expectation = "the machine";
        finding = "an account";
      }
      {
        variant = "authority_absence";
        key = "flavors.(flavor).stray";
        expectation = null;
        finding = null;
      }
      {
        variant = "authority_mismatch";
        key = "preferences.(user).bootloader";
        expectation = "an account";
        finding = "the machine";
      }
    ];
  }
  {
    name = "a port with both markers is an authority mismatch where either is admitted";
    outcome = map error_variant (composition double_tree).errors;
    expectation = [
      {
        variant = "authority_mismatch";
        key = "flavors.(flavor).applications.terminal";
        expectation = "the machine or an account";
        finding = "the machine and an account";
      }
    ];
  }
  {
    name = "an authority mismatch names the directory of its port";
    outcome = map (
      stated_error: stated_error.directory or null
    ) (composition checked_tree).errors;
    expectation = [
      [
        "flavors"
        "applications"
        "terminal"
        "theme"
      ]
      [
        "flavors"
        "display"
        "fonts"
        "monospace"
      ]
      [
        "flavors"
        "stray"
      ]
      [
        "preferences"
        "bootloader"
      ]
    ];
  }
]
