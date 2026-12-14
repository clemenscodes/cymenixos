{
  core,
  packages,
  invocation_program,
  account_home,
  state_path,
  profile_path,
  session_environment,
  field_values,
  offer_values,
}:
{
  user_name,
  offers,
  service_directory ? null,
}:
let
  inherit (builtins) attrNames toJSON;
  inherit (packages)
    buildEnv
    cymenixos
    lib
    linkFarm
    writeText
    ;
  inherit (lib) concatMapStrings optional;
  inherit (core) process;
  home = account_home user_name;
  home_path = path: "${home}/${path}";
  profile = buildEnv {
    name = "home-${user_name}-programs";
    paths = field_values [ "programs" ] home_values;
    postBuild = ''
      rm --recursive --force "$out/lib/systemd" "$out/share/systemd" "$out/etc/systemd"
    '';
  };
  profile_link = {
    path = profile_path;
    target = "${profile}";
  };
  home_values = offer_values offers;
  variable_record = offer: {
    inherit (offer) path;
    variables =
      field_values
        [
          "session"
          "variables"
        ]
        [ offer.value ];
  };
  profile_directory = home_path profile_path;
  search_variable = name: value: {
    inherit name value;
    separator = ":";
  };
  profile_record = {
    path = [ "profile" ];
    variables = [
      (search_variable "PATH" "${profile_directory}/bin")
      (search_variable "XDG_DATA_DIRS" "${profile_directory}/share")
    ];
  };
  platform_record = {
    path = [ "platform" ];
    variables = [
      (search_variable "PATH" "\${PATH}")
      (search_variable "XDG_DATA_DIRS" "/usr/local/share:/usr/share")
    ];
  };
  environment_value = session_environment (
    [ profile_record ] ++ map variable_record offers ++ [ platform_record ]
  );
  variable_line =
    name:
    let
      variable_value = environment_value.variables.${name};
      escaped_text = environment_value.escaped_value variable_value;
    in
    "export ${name}=\"${escaped_text}\"\n";
  variable_names = attrNames environment_value.variables;
  session_environment_text = concatMapStrings variable_line variable_names;
  environment = writeText "environment" session_environment_text;
  directory_entry = directory: {
    path = home_path directory.path;
    inherit (directory) mode;
    kind = "directory";
  };
  link_entry = link: {
    path = home_path link.path;
    inherit (link) target;
    kind = "link";
  };
  file_entry = file: {
    path = home_path file.path;
    inherit (file) source mode;
    kind = "file";
  };
  directory_entries = map directory_entry (
    field_values [ "directories" ] home_values
  );
  links = field_values [ "links" ] home_values ++ [ profile_link ];
  link_entries = map link_entry links;
  files = field_values [ "files" ] home_values;
  file_entries = map file_entry files;
  entries = directory_entries ++ link_entries ++ file_entries;
  configuration_record = writeText "configuration.json" (toJSON entries);
  record_entry = {
    name = "configuration.json";
    path = configuration_record;
  };
  record = linkFarm "home-${user_name}-record" [ record_entry ];
  state_directory = home_path state_path;
  placement_invocation = process.invocation "${cymenixos}/bin/cymenixos" [
    "place"
    "${record}"
    state_directory
  ];
  invocations = [
    placement_invocation
  ]
  ++ field_values [ "activation" ] home_values;
  activation = invocation_program.executable {
    name = "activation";
    inherit invocations;
  };
  service_entry = {
    name = "services";
    path = service_directory;
  };
  service_entries = optional (service_directory != null) service_entry;
  generation_entries = [
    {
      name = "activation";
      path = activation;
    }
    record_entry
    {
      name = "profile";
      path = profile;
    }
    {
      name = "environment";
      path = environment;
    }
  ]
  ++ service_entries;
in
{
  inherit
    entries
    profile
    invocations
    ;
  session_environment = session_environment_text;
  inherit (environment_value) errors;
  generation = linkFarm "home-${user_name}" generation_entries;
}
