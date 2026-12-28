{ cymenixos, ... }:
let
  inherit (cymenixos.packages) lib;
  inherit (lib) hasInfix;
  access_table = import ../. { inherit lib; };
  audio_access = {
    kind_name = "audio";
    accounts = [ "alice" ];
    session_marker = "uaccess";
  };
  access_outcome =
    accesses:
    access_table.outcome {
      inherit accesses;
      device_kinds = [ ];
    };
  outcome = access_outcome [ audio_access ];
  bare_outcome = access_outcome [ ];
  bridge_match = ''SUBSYSTEM=="usb", ATTRS{idVendor}=="0403", ATTRS{idProduct}=="6014"'';
  bridge_access = {
    kind_name = "bus_bridge";
    accounts = [ "alice" ];
    session_marker = "uaccess";
  };
  bridge_outcome = access_table.outcome {
    accesses = [ bridge_access ];
    device_kinds = [
      {
        name = "bus_bridge";
        matches = [ bridge_match ];
      }
    ];
  };
  kvm_line = ''KERNEL=="kvm|vhost-net|vhost-vsock", GROUP="kvm", MODE="0660"'';
  render_match = ''SUBSYSTEM=="drm", KERNEL=="card*|renderD*"'';
  render_line = ''${render_match}, GROUP="render", MODE="0660"'';
  resource_manager_match = ''SUBSYSTEM=="tpmrm", KERNEL=="tpmrm[0-9]*"'';
  module_line = ''${resource_manager_match}, GROUP="tss", MODE="0660"'';
  module_access = {
    kind_name = "trusted_platform_module";
    accounts = [ "alice" ];
    session_marker = null;
  };
  module_outcome = access_outcome [ module_access ];
in
[
  {
    name = "every kind gives its devices its group and the mode 0660";
    outcome = hasInfix kvm_line bare_outcome.text;
    expectation = true;
  }
  {
    name = "the render nodes reach no one without a grant";
    outcome = hasInfix render_line bare_outcome.text;
    expectation = true;
  }
  {
    name = "the resource managers of the module reach no one without a grant";
    outcome = hasInfix module_line bare_outcome.text;
    expectation = true;
  }
  {
    name = "the raw device of the module retains the mode the kernel gives it";
    outcome = hasInfix ''KERNEL=="tpm[0-9]*"'' bare_outcome.text;
    expectation = false;
  }
  {
    name = "an account granted the module is a member of the group tss";
    outcome = module_outcome.memberships;
    expectation = [
      {
        group = "tss";
        account = "alice";
      }
    ];
  }
  {
    name = "eudev knows the devices of the trusted platform module";
    outcome = module_outcome.unknown_kind_names;
    expectation = [ ];
  }
  {
    name = "an access bound to presence marks the devices of its kind";
    outcome = hasInfix ''SUBSYSTEM=="sound", TAG+="uaccess"'' outcome.text;
    expectation = true;
  }
  {
    name = "no access marks no device";
    outcome = hasInfix "TAG+=" bare_outcome.text;
    expectation = false;
  }
  {
    name = "an account of an access is a member of the group of its kind";
    outcome = outcome.memberships;
    expectation = [
      {
        group = "audio";
        account = "alice";
      }
    ];
  }
  {
    name = "a kind eudev does not know is named";
    outcome =
      (access_outcome [
        {
          kind_name = "printer";
          accounts = [ ];
          session_marker = null;
        }
      ]).unknown_kind_names;
    expectation = [ "printer" ];
  }
  {
    name = "the groups of the access name every group once";
    outcome = bare_outcome.groups;
    expectation = [
      "audio"
      "video"
      "game_controller"
      "render"
      "kvm"
      "dialout"
      "tss"
    ];
  }
  {
    name = "a kind of a peripheral gives its devices its group and marks them for presence";
    outcome = {
      mode = hasInfix ''${bridge_match}, GROUP="bus_bridge", MODE="0660"'' bridge_outcome.text;
      marker = hasInfix ''${bridge_match}, TAG+="uaccess"'' bridge_outcome.text;
      inherit (bridge_outcome) memberships unknown_kind_names;
    };
    expectation = {
      mode = true;
      marker = true;
      memberships = [
        {
          group = "bus_bridge";
          account = "alice";
        }
      ];
      unknown_kind_names = [ ];
    };
  }
]
