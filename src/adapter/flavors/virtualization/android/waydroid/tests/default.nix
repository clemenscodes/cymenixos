{ cymenixos, ... }:
let
  inherit (builtins)
    filter
    head
    match
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/virtualization/android";
  inherit (node.adapters) waydroid;
  outcome =
    {
      android ? { },
      settings ? { },
    }:
    waydroid.implementation {
      node = filling {
        type = node.port.settings;
        value = android;
      };
      settings = filling {
        type = waydroid.settings;
        value = settings;
      };
      dependencies = { };
      contributions = [ ];
      collection = { };
      entries = {
        flavor = "desktop";
        adapter = "waydroid";
      };
      manifest = { };
      context = { };
    };
  receiver_key = contribution: contribution.receiver.key;
  receiver_keys = arguments: map receiver_key (outcome arguments).contributions;
  port_key = key: "flavors.(flavor).${key}";
  received_value =
    arguments: key:
    let
      receiver_match = contribution: contribution.receiver.key == port_key key;
      received = filter receiver_match (outcome arguments).contributions;
    in
    (head received).value;
  store_name = path: head (match "/nix/store/[a-z0-9]+-([^/]*).*" "${path}");
  package_name =
    path:
    let
      name = store_name path;
      versioned = match "(.*)-[0-9][^-]*" name;
    in
    if versioned == null then name else head versioned;
  package_file = path: head (match "/nix/store/[a-z0-9]+-[^/]*(.*)" "${path}");
  container_service =
    arguments: head (received_value arguments "startup.init").services;
  display_arguments =
    arguments:
    map (argument: argument.text)
      (container_service arguments).invocation.arguments;
  hierarchy = received_value { } "base.hierarchy";
  default_settings = filling {
    type = waydroid.settings;
    value = { };
  };
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = waydroid.settings;
        inherit value;
      }
    );
in
[
  {
    name = "waydroid contributes to five ports of the flavor";
    outcome = receiver_keys { };
    expectation = [
      "flavors.(flavor).startup.init"
      "flavors.(flavor).services.message_bus"
      "flavors.(flavor).startup.kernel"
      "flavors.(flavor).network.protection.firewall"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "the container of android is a service of the init";
    outcome =
      let
        service = container_service { };
      in
      {
        inherit (service) name;
        package = package_name service.invocation.program;
        file = package_file service.invocation.program;
      };
    expectation = {
      name = "waydroid";
      package = "waydroid-container-start";
      file = "/bin/waydroid-container-start";
    };
  }
  {
    name = "a display left to android hands the container no property";
    outcome = display_arguments { };
    expectation = [
      ""
      ""
      ""
    ];
  }
  {
    name = "the display of the port reaches the container as its properties";
    outcome = display_arguments {
      android.display = {
        density = 320;
        size = {
          width = 3840;
          height = 2160;
        };
      };
    };
    expectation = [
      "320"
      "3840"
      "2160"
    ];
  }
  {
    name = "the bus of the system knows the container of android";
    outcome =
      map package_name
        (received_value { } "services.message_bus").providers;
    expectation = [ "waydroid" ];
  }
  {
    name = "the kernel reports the pressure of its resources to android";
    outcome = (received_value { } "startup.kernel").parameters;
    expectation = [ "psi=1" ];
  }
  {
    name = "the hierarchy states the binder of android and its state";
    outcome = {
      programs = map package_name hierarchy.programs;
      files = map (file: file.path) hierarchy.configuration_files;
      inherit (hierarchy) directories;
    };
    expectation = {
      programs = [ "waydroid" ];
      files = [ "/etc/gbinder.d/waydroid.conf" ];
      directories = [
        { path = "/var/lib/waydroid"; }
        { path = "/var/lib/misc"; }
      ];
    };
  }
  {
    name = "the firewall admits addresses and names for android on its bridge";
    outcome = (received_value { } "network.protection.firewall").bridges;
    expectation = [ "waydroid0" ];
  }
  {
    name = "waydroid states no error";
    outcome = (outcome { }).errors or [ ];
    expectation = [ ];
  }
  {
    name = "waydroid writes its rules of nftables by default";
    outcome = default_settings.package.outPath;
    expectation = cymenixos.packages.waydroid-nftables.outPath;
  }
  {
    name = "a package that is a text is refused";
    outcome = setting_variants { package = "waydroid"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting that waydroid does not declare is refused";
    outcome = setting_variants { image = "lineage"; };
    expectation = [ "field_excess" ];
  }
]
