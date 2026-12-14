{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    selection
    table
    type
    ;
  inherit (cymenixos.linux.structures) channels;
  inherit (builtins)
    attrNames
    concatMap
    concatStringsSep
    filter
    hasAttr
    head
    length
    lessThan
    sort
    ;
  inherit (packages) callPackage lib writeText;
  inherit (lib)
    getAttrFromPath
    getExe
    optional
    optionals
    unique
    ;
  inherit (table) identity;
  inherit (ports.flavors) applications;
  inherit (applications) associations;
  roles = cymenixos.applications.roles associations.dependencies;
  role_name = stated_role: stated_role.name;
  role_table = table role_name identity roles;
  role_key = stated_role: (getAttrFromPath stated_role.path applications).key;
  claim = role: adapter_name: interface: desktop_entry: media_type: {
    inherit
      role
      adapter_name
      desktop_entry
      media_type
      ;
    default = interface.default_selection or false;
  };
  interface_claims =
    role: adapter_name: interface: desktop_entry:
    let
      presence = desktop_entry != null;
      media_types = unique interface.application.media_types;
      role_claim = claim role adapter_name interface desktop_entry;
    in
    optionals presence (map role_claim media_types);
  entry_presence = naming: naming.desktop_entry != null;
  claim_default = stated_claim: stated_claim.default;
  claim_role = stated_claim: stated_claim.role;
  claim_media_type = stated_claim: stated_claim.media_type;
  claim_path =
    stated_claim:
    let
      inherit (stated_claim) role adapter_name;
    in
    role_table.${role}.path
    ++ [
      "adapters"
      adapter_name
    ];
  defaults_path = media_type: [
    "defaults"
    media_type
  ];
  association_line =
    media_type: desktop_entry:
    concatStringsSep "=" [
      media_type
      desktop_entry
    ];
  resolution = lines: errors: { inherit lines errors; };
  cache_program = callPackage ./cache_program { };
  association_list =
    lines:
    let
      association_text = concatStringsSep "\n" lines;
    in
    writeText "mimeapps.list" ''
      [Added Associations]
      ${association_text}

      [Default Applications]
      ${association_text}
    '';
in
adapter {
  port = associations;
  name = "xdg_mime";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "home"
    "root"
  ];
  required_realizations = [ "root" ];
  dependencies.realizations.applications = type.realizations "applications" channels.applications;
  implementation =
    { node, dependencies, ... }:
    let
      inherit (node) defaults;
      namings = filter entry_presence (
        cymenixos.linux.offer_values dependencies.realizations.applications
      );
      application_entry =
        application:
        let
          command_presence = naming: naming.command == application.command;
          matches = filter command_presence namings;
        in
        if application == null || matches == [ ] then
          null
        else
          (head matches).desktop_entry;
      role_interfaces = stated_role: getAttrFromPath stated_role.path dependencies;
      stated_role_claims =
        stated_role:
        let
          interfaces = role_interfaces stated_role;
          adapter_claims =
            adapter_name:
            let
              interface = interfaces.${adapter_name};
              desktop_entry = application_entry interface.application;
            in
            interface_claims stated_role.name adapter_name interface desktop_entry;
        in
        concatMap adapter_claims (attrNames interfaces);
      claims = concatMap stated_role_claims roles;
      stated_media_types = map claim_media_type claims ++ attrNames defaults;
      media_types = sort lessThan (unique stated_media_types);
      type_claims =
        media_type:
        let
          type_presence = stated_claim: stated_claim.media_type == media_type;
        in
        filter type_presence claims;
      collision =
        media_type: providers:
        error.collision.offer {
          path = defaults_path media_type;
          inherit providers;
        };
      claim_line =
        media_type: stated_claim:
        association_line media_type stated_claim.desktop_entry;
      role_choice =
        media_type: role_claims:
        let
          default_claims = filter claim_default role_claims;
          chosen_claims = if length role_claims == 1 then role_claims else default_claims;
          providers = map claim_path role_claims;
        in
        if chosen_claims != [ ] then
          resolution [ (claim_line media_type (head chosen_claims)) ] [ ]
        else
          resolution [ ] [ (collision media_type providers) ];
      role_application =
        stated_role:
        (selection.default_interface (role_interfaces stated_role)).application or null;
      stated_role_presence = stated_role: role_interfaces stated_role != { };
      default_resolution =
        media_type: role:
        let
          role_presence = stated_claim: stated_claim.role == role;
          default_claims = filter role_presence (type_claims media_type);
          stated_role = role_table.${role};
          application = role_application stated_role;
          desktop_entry = application_entry application;
          path = defaults_path media_type;
          absence = error.absence.dependency {
            inherit path;
            dependency_name = role;
            key = role_key stated_role;
          };
          mismatch = error.mismatch.type {
            inherit path;
            expectation = "a role with a desktop entry";
            finding = "${role} without one";
          };
        in
        if default_claims != [ ] then
          role_choice media_type default_claims
        else if !(stated_role_presence stated_role) then
          resolution [ ] [ absence ]
        else if desktop_entry == null then
          resolution [ ] [ mismatch ]
        else
          resolution [ (association_line media_type desktop_entry) ] [ ];
      claim_resolution =
        media_type:
        let
          stated_claims = type_claims media_type;
          claimed_names = unique (map claim_role stated_claims);
          claimed_path = name: role_table.${name}.path;
          providers = map claimed_path claimed_names;
        in
        if length claimed_names == 1 then
          role_choice media_type stated_claims
        else
          resolution [ ] [ (collision media_type providers) ];
      type_resolution =
        media_type:
        if hasAttr media_type defaults then
          default_resolution media_type defaults.${media_type}
        else
          claim_resolution media_type;
      resolutions = map type_resolution media_types;
      resolution_lines = media_resolution: media_resolution.lines;
      resolution_errors = media_resolution: media_resolution.errors;
      lines = concatMap resolution_lines resolutions;
      association_files = optional (lines != [ ]) {
        path = ".config/mimeapps.list";
        source = "${association_list lines}";
      };
    in
    {
      interface.realization = {
        home = [ { files = association_files; } ];
        root = [ { program_caches = [ (getExe cache_program) ]; } ];
      };
      errors = concatMap resolution_errors resolutions;
    };
}
