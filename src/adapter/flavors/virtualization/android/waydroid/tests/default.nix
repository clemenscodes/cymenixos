{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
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
      locale ? null,
      time_zone ? null,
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
      dependencies = { inherit locale time_zone; };
      collection = { };
      entries = {
        flavor = "desktop";
        adapter = "waydroid";
      };
      manifest = { };
      context = { };
    };
  channel_names = arguments: attrNames (outcome arguments).interface.realization;
  received_value =
    arguments: channel: head (outcome arguments).interface.realization.${channel};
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
    arguments: head (received_value arguments "services").services;
  container_arguments =
    arguments:
    map (argument: argument.text)
      (container_service arguments).invocation.arguments;
  root_work = received_value { } "root";
  regional_arguments = {
    locale = {
      language_tag = "de_DE.UTF-8";
      paper = "a4";
      archive = "/usr/lib/locale/locale-archive";
    };
    time_zone.name = "Europe/Berlin";
  };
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
    name = "waydroid offers its realization in five channels";
    outcome = channel_names { };
    expectation = [
      "bus"
      "drivers"
      "firewall"
      "root"
      "services"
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
    outcome = container_arguments { };
    expectation = [
      ""
      ""
      ""
      ""
      ""
    ];
  }
  {
    name = "the display of the port reaches the container as its properties";
    outcome = container_arguments {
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
      ""
      ""
    ];
  }
  {
    name = "the locale and the time zone of the machine reach the container as its properties";
    outcome = container_arguments regional_arguments;
    expectation = [
      ""
      ""
      ""
      "de-DE"
      "Europe/Berlin"
    ];
  }
  {
    name = "an exception replaces the locale and the time zone it states";
    outcome = container_arguments (
      regional_arguments
      // {
        android.region = {
          locale.language_tag = "en_GB.UTF-8";
          time_zone.name = "Europe/London";
        };
      }
    );
    expectation = [
      ""
      ""
      ""
      "en-GB"
      "Europe/London"
    ];
  }
  {
    name = "an exception that declines the locale and the time zone retains them to android";
    outcome = container_arguments (
      regional_arguments
      // {
        android.region = {
          locale = null;
          time_zone = null;
        };
      }
    );
    expectation = [
      ""
      ""
      ""
      ""
      ""
    ];
  }
  {
    name = "an exception of the time zone without a time zone is an error";
    outcome =
      map (concern_error: concern_error.variant)
        (outcome { android.region.time_zone.name = "Europe/London"; }).errors;
    expectation = [ "concern_absence" ];
  }
  {
    name = "the bus of the system knows the container of android";
    outcome = map package_name (received_value { } "bus").providers;
    expectation = [ "waydroid" ];
  }
  {
    name = "the kernel reports the pressure of its resources to android";
    outcome = (received_value { } "drivers").parameters;
    expectation = [ "psi=1" ];
  }
  {
    name = "the root states the binder of android and its state";
    outcome = {
      programs = map package_name root_work.programs;
      files = map (file: file.path) root_work.configuration_files;
      inherit (root_work) directories;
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
    outcome = (received_value { } "firewall").bridges;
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
