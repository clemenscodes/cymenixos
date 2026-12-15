{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatMap
    filter
    head
    mapAttrs
    toJSON
    ;
  inherit (cymenixos)
    adapter
    linux
    packages
    ports
    type
    ;
  inherit (packages) lib linkFarm writeText;
  inherit (lib) genAttrs optional;
  inherit (cymenixos.generation) manifest_record;
  inherit (linux.structures) channels;
  inherit (linux)
    boot_menu
    command_assembly
    command_composition
    home
    offer_values
    printable_value
    reference_page
    ;
  channel_reading = channel: type.realizations channel channels.${channel};
  flavor_presence = flavor: offer: (offer.entry_names.flavor or null) == flavor;
  manifest_document =
    flavor: manifest:
    let
      flavor_entry_presence = entry: (entry.entry_names.flavor or flavor) == flavor;
    in
    map manifest_record (filter flavor_entry_presence manifest);
in
adapter {
  port = ports.system.platform;
  name = "linux";
  kernel_interfaces = [ "linux" ];
  dependencies.realizations = {
    home = channel_reading "home";
    root = channel_reading "root";
    initramfs = channel_reading "initramfs";
    bootloader = channel_reading "bootloader";
  };
  implementation =
    {
      dependencies,
      manifest,
      reference,
      ...
    }:
    let
      inherit (dependencies) realizations;
      flavor_names = attrNames dependencies.flavors.entries;
      inherit (dependencies.flavors.settings) default_flavor;
      user_names =
        if dependencies.users == null then [ ] else dependencies.users.accounts;
      bootloader_work =
        if realizations.bootloader == [ ] then
          null
        else
          (head realizations.bootloader).value;
      kernel = flavor: dependencies.kernels.${flavor};
      initramfs = flavor: dependencies.initramfs.${flavor};
      boot_record = flavor: {
        kernel = (kernel flavor).image;
        initramfs = (initramfs flavor).image;
        inherit (kernel flavor) parameters;
        inherit (bootloader_work) menu files;
        firmware_selection = bootloader_work.firmware_selections.${flavor} or null;
        inherit (bootloader_work) card_signature;
      };
      boot_entries =
        flavor:
        optional (bootloader_work != null) {
          name = "boot.json";
          path = writeText "boot.json" (toJSON (boot_record flavor));
        };
      initramfs_entry = offer: {
        name = "initramfs_modules";
        path = offer.value.modules;
      };
      initramfs_entries =
        flavor:
        map initramfs_entry (filter (flavor_presence flavor) realizations.initramfs);
      startup_entries =
        flavor:
        dependencies.inits.${flavor}.generation_entries
        ++ [
          {
            name = "kernel";
            path = (kernel flavor).image;
          }
          {
            name = "initramfs";
            path = (initramfs flavor).image;
          }
        ]
        ++ initramfs_entries flavor
        ++ boot_entries flavor;
      authorization_grants =
        flavor:
        let
          authorization = dependencies.authorizations.${flavor} or null;
        in
        if authorization == null then [ ] else authorization.grants;
      home_entries = _: flavor_home: flavor_home.entries;
      flavor_manifest = flavor: {
        instances = manifest_document flavor manifest;
        grants = authorization_grants flavor;
        homes = mapAttrs home_entries (flavor_homes flavor);
      };
      manifest_entry = flavor: {
        name = "manifest.json";
        path = writeText "manifest.json" (toJSON (flavor_manifest flavor));
      };
      user_home =
        flavor: user_name:
        let
          user_presence =
            offer:
            flavor_presence flavor offer && (offer.entry_names.user or null) == user_name;
          account_services = dependencies.account_services.${flavor} or null;
          service_directories =
            if account_services == null then { } else account_services.service_directories;
        in
        home {
          inherit user_name;
          offers = filter user_presence realizations.home;
          service_directory = service_directories.${user_name} or null;
        };
      flavor_homes = flavor: genAttrs user_names (user_home flavor);
      home_link = flavor: user_name: {
        name = "homes/${user_name}";
        path = (user_home flavor user_name).generation;
      };
      flavor_entries =
        flavor:
        startup_entries flavor
        ++ [ (manifest_entry flavor) ]
        ++ map (home_link flavor) user_names;
      flavor_generation = flavor: linkFarm "flavor-${flavor}" (flavor_entries flavor);
      printable_reference = printable_value reference;
      flavors_record = writeText "flavors.json" (toJSON {
        inherit default_flavor;
        flavors = flavor_names;
      });
      flavor_link = flavor: {
        name = "flavors/${flavor}";
        path = flavor_generation flavor;
      };
      storage_document =
        if dependencies.disks == null then null else dependencies.disks.storage;
      storage_entries = optional (storage_document != null) {
        name = "storage.json";
        path = storage_document;
      };
      generation_entries = [
        {
          name = "flavors.json";
          path = flavors_record;
        }
        {
          name = "reference.json";
          path = writeText "reference.json" (toJSON printable_reference);
        }
        {
          name = "reference.html";
          path = reference_page printable_reference;
        }
        {
          name = "cymenixos";
          path = command_assembly { };
        }
      ]
      ++ storage_entries
      ++ map flavor_link flavor_names;
      generation = linkFarm "generation" generation_entries;
      boot_entry = flavor: {
        generation = flavor_generation flavor;
        kernel = (kernel flavor).image;
        initramfs = (initramfs flavor).image;
        parameters = (kernel flavor).parameters ++ [
          (boot_menu.activation_parameter generation flavor)
        ];
      };
      default_flavor_presence =
        offer: (offer.entry_names.flavor or default_flavor) == default_flavor;
      root_values = offer_values (filter default_flavor_presence realizations.root);
      home_errors =
        let
          flavor_errors =
            flavor:
            let
              user_errors = user_name: (user_home flavor user_name).errors;
            in
            concatMap user_errors user_names;
        in
        concatMap flavor_errors flavor_names;
    in
    {
      errors = home_errors;
      interface = {
        inherit generation default_flavor;
        flavors = genAttrs flavor_names boot_entry;
        flavor_order = boot_menu.flavor_order {
          inherit flavor_names default_flavor;
        };
        homes = genAttrs flavor_names flavor_homes;
        manifests = genAttrs flavor_names flavor_manifest;
        bootloader = bootloader_work;
        command = command_composition.command root_values;
      };
    };
}
