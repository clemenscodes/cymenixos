{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
    attrNames
    concatMap
    concatStringsSep
    elem
    elemAt
    filter
    hasAttr
    head
    length
    lessThan
    listToAttrs
    match
    sort
    ;
  inherit (packages) lib writeText xdg-utils;
  inherit (lib)
    getAttrFromPath
    nameValuePair
    optional
    optionals
    splitString
    unique
    ;
  inherit (core.module_system) adapter contribution error;
  inherit (ports) preferences;
  inherit (ports.flavors) applications;
  inherit (applications) associations;
  dependency_names = attrNames associations.dependencies;
  entry_segments = name: match "(.*)\\.\\((.*)\\)" name;
  entry_presence = name: entry_segments name != null;
  entry_role =
    name:
    let
      segments = entry_segments name;
    in
    {
      name = head segments;
      entry = elemAt segments 1;
    };
  entry_roles = map entry_role (filter entry_presence dependency_names);
  role_name = stated_role: stated_role.name;
  entry_role_names = map role_name entry_roles;
  entry_role_presence = name: elem name entry_role_names;
  single_presence = name: !(entry_presence name || entry_role_presence name);
  single_role_names = filter single_presence dependency_names;
  role_path = name: splitString "." name;
  role_key = name: (getAttrFromPath (role_path name) applications).key;
  whole_application = interface: interface;
  editor_application = interface: interface.application;
  application_selections."text.editors" = editor_application;
  selection = name: application_selections.${name} or whole_application;
  entry_role_pair = stated_role: nameValuePair stated_role.name stated_role;
  entry_role_table = listToAttrs (map entry_role_pair entry_roles);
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
    role_path role ++ optional (entry != null) entry;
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
      entry_interfaces =
        stated_role: dependencies."${stated_role.name}.(${stated_role.entry})";
      entry_application =
        stated_role: entry_name:
        let
          interfaces = entry_interfaces stated_role;
        in
        selection stated_role.name interfaces.${entry_name};
      default_entry_name =
        stated_role:
        let
          inherit (stated_role) name entry;
          collection = dependencies.${name};
        in
        collection.settings."default_${entry}" or null;
      default_entry_pair =
        stated_role:
        let
          default_name = default_entry_name stated_role;
        in
        nameValuePair stated_role.name default_name;
      default_entries = listToAttrs (map default_entry_pair entry_roles);
      single_claims = name: application_claims name null dependencies.${name};
      entry_claims =
        stated_role:
        let
          entry_claim =
            entry_name:
            application_claims stated_role.name entry_name (
              entry_application stated_role entry_name
            );
        in
        concatMap entry_claim (attrNames (entry_interfaces stated_role));
      claims =
        let
          role_claims = concatMap single_claims single_role_names;
        in
        role_claims ++ concatMap entry_claims entry_roles;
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
          default_entry = default_entries.${(head role_claims).role} or null;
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
        role:
        let
          stated_role = entry_role_table.${role};
          default_name = default_entry_name stated_role;
        in
        if !(entry_role_presence role) then
          dependencies.${role}
        else if default_name == null then
          null
        else
          entry_application stated_role default_name;
      stated_role_presence =
        role:
        if entry_role_presence role then
          entry_interfaces entry_role_table.${role} != { }
        else
          dependencies.${role} != null;
      default_resolution =
        media_type: role:
        let
          role_presence = stated_claim: stated_claim.role == role;
          role_claims = filter role_presence (type_claims media_type);
          application = role_application role;
          desktop_entry = application.desktop_entry or null;
          path = defaults_path media_type;
          absence = error.absence.dependency {
            inherit path;
            dependency_name = role;
            key = role_key role;
          };
          mismatch = error.mismatch.type {
            inherit path;
            expectation = "a role with a desktop entry";
            finding = "${role} without one";
          };
        in
        if role_claims != [ ] then
          role_choice media_type role_claims
        else if !(stated_role_presence role) then
          resolution [ ] [ absence ]
        else if desktop_entry == null then
          resolution [ ] [ mismatch ]
        else
          resolution [ (association_line media_type desktop_entry) ] [ ];
      claim_resolution =
        media_type:
        let
          stated_claims = type_claims media_type;
          roles = unique (map claim_role stated_claims);
        in
        if length roles == 1 then
          role_choice media_type stated_claims
        else
          resolution [ ] [ (collision media_type (map role_path roles)) ];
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
      default_command =
        role:
        let
          application =
            if dependencies.${role} == null then null else role_application role;
        in
        if application == null then null else application.command;
      command_variables =
        name: role:
        let
          command = default_command role;
        in
        optional (command != null) {
          inherit name;
          value = command;
        };
      variables =
        command_variables "EDITOR" "text.editors"
        ++ command_variables "BROWSER" "browsers";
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
          session = { inherit variables; };
        })
      ];
      errors = concatMap resolution_errors resolutions;
    };
}
