{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    error
    packages
    ports
    table
    ;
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
  inherit (packages) lib writeText xdg-utils;
  inherit (lib)
    getAttrFromPath
    optional
    optionals
    unique
    ;
  inherit (table) identity;
  inherit (ports) preferences;
  inherit (ports.flavors) applications;
  inherit (applications) associations;
  roles = cymenixos.applications.roles associations.dependencies;
  role_name = stated_role: stated_role.name;
  entry_presence = stated_role: stated_role.placeholder != null;
  role_table = table role_name identity roles;
  role_key = stated_role: (getAttrFromPath stated_role.path applications).key;
  claim = role: entry: application: media_type: {
    inherit role entry media_type;
    inherit (application) desktop_entry;
  };
  application_claims =
    role: entry: application:
    let
      presence = application != null && application.desktop_entry != null;
      media_types = unique application.media_types;
    in
    optionals presence (map (claim role entry application) media_types);
  claim_role = stated_claim: stated_claim.role;
  claim_media_type = stated_claim: stated_claim.media_type;
  claim_path =
    stated_claim:
    let
      inherit (stated_claim) role entry;
    in
    role_table.${role}.path ++ optional (entry != null) entry;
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
  receivers = [ preferences ];
  implementation =
    { node, dependencies, ... }:
    let
      inherit (node) defaults;
      role_value = stated_role: getAttrFromPath stated_role.path dependencies;
      entry_interfaces = stated_role: (role_value stated_role).entries;
      entry_application =
        stated_role: entry_name:
        (entry_interfaces stated_role).${entry_name}.application;
      default_entry_name =
        stated_role:
        let
          inherit (stated_role) placeholder;
          inherit (role_value stated_role) collection;
        in
        collection.settings."default_${placeholder}" or null;
      single_application = stated_role: (role_value stated_role).application or null;
      stated_role_claims =
        stated_role:
        let
          inherit (stated_role) name;
          entry_claim =
            entry_name:
            application_claims name entry_name (entry_application stated_role entry_name);
          entry_names = attrNames (entry_interfaces stated_role);
        in
        if entry_presence stated_role then
          concatMap entry_claim entry_names
        else
          application_claims name null (single_application stated_role);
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
        media_type: contributors:
        error.collision.contribution {
          path = defaults_path media_type;
          inherit contributors;
        };
      claim_line =
        media_type: stated_claim:
        association_line media_type stated_claim.desktop_entry;
      role_choice =
        media_type: role_claims:
        let
          claimed_role = role_table.${(head role_claims).role};
          default_entry = default_entry_name claimed_role;
          default_presence = stated_claim: stated_claim.entry == default_entry;
          default_claims = filter default_presence role_claims;
          chosen_claims =
            if length role_claims == 1 then
              role_claims
            else if default_entry != null then
              default_claims
            else
              [ ];
          contributors = map claim_path role_claims;
        in
        if chosen_claims != [ ] then
          resolution [ (claim_line media_type (head chosen_claims)) ] [ ]
        else
          resolution [ ] [ (collision media_type contributors) ];
      role_application =
        stated_role:
        let
          default_name = default_entry_name stated_role;
        in
        if !(entry_presence stated_role) then
          single_application stated_role
        else if default_name == null then
          null
        else
          entry_application stated_role default_name;
      stated_role_presence =
        stated_role:
        if entry_presence stated_role then
          entry_interfaces stated_role != { }
        else
          role_value stated_role != null;
      default_resolution =
        media_type: role:
        let
          role_presence = stated_claim: stated_claim.role == role;
          default_claims = filter role_presence (type_claims media_type);
          stated_role = role_table.${role};
          application = role_application stated_role;
          desktop_entry = application.desktop_entry or null;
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
          contributors = map claimed_path claimed_names;
        in
        if length claimed_names == 1 then
          role_choice media_type stated_claims
        else
          resolution [ ] [ (collision media_type contributors) ];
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
      contributions = [
        (contribution preferences {
          programs = [ xdg-utils ];
          files = association_files;
        })
      ];
      errors = concatMap resolution_errors resolutions;
    };
}
