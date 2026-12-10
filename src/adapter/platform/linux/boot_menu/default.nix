let
  inherit (builtins)
    attrNames
    concatStringsSep
    elem
    filter
    replaceStrings
    stringLength
    substring
    ;
  mount_prefix =
    mount_point:
    let
      mount_length = stringLength mount_point;
      mount_end = substring (mount_length - 1) 1 mount_point;
    in
    if mount_end == "/" then
      substring 0 (mount_length - 1) mount_point
    else
      mount_point;
  location =
    mount_point: system_path:
    let
      prefix = mount_prefix mount_point;
      prefix_length = stringLength prefix;
      prefix_remainder =
        substring prefix_length (stringLength system_path)
          system_path;
      boundary_presence =
        prefix_remainder == "" || substring 0 1 prefix_remainder == "/";
      prefix_presence =
        substring 0 prefix_length system_path == prefix && boundary_presence;
      remainder = if prefix_presence then prefix_remainder else system_path;
    in
    if substring 0 1 remainder == "/" then remainder else "/${remainder}";
  flavor_order =
    { flavor_names, default_flavor }:
    let
      default_mismatch = flavor: flavor != default_flavor;
      remaining_flavors = filter default_mismatch flavor_names;
      default_flavors =
        if elem default_flavor flavor_names then [ default_flavor ] else [ ];
    in
    default_flavors ++ remaining_flavors;
  activation_parameter =
    generation: flavor: "init=${generation}/flavors/${flavor}/activation";
  placeholders = [
    "@title@"
    "@identifier@"
    "@kernel@"
    "@initramfs@"
    "@parameters@"
  ];
  menu =
    {
      bootloader,
      hierarchies,
      default_flavor,
    }:
    let
      inherit (bootloader) files;
      boot_location = location files.mount_point;
      flavors = flavor_order {
        flavor_names = attrNames hierarchies;
        inherit default_flavor;
      };
      generation_directory = "${files.directory}/@generation_name@";
      flavor_directory = flavor: "${generation_directory}/${flavor}";
      entry =
        flavor:
        let
          hierarchy = hierarchies.${flavor};
          activation = activation_parameter "@generation@" flavor;
          parameters = hierarchy.parameters ++ [ activation ];
          values = [
            "cymenixos 1 ${flavor}"
            "${flavor}-1"
            (boot_location "${flavor_directory flavor}/kernel")
            (boot_location "${flavor_directory flavor}/initramfs")
            (concatStringsSep " " parameters)
          ];
        in
        replaceStrings placeholders values bootloader.menu.entry_template;
      entries = concatStringsSep "" (map entry flavors);
    in
    {
      flavor_order = flavors;
      text = bootloader.menu.header + entries;
    };
in
{
  inherit
    location
    flavor_order
    activation_parameter
    menu
    ;
}
