{
  packages,
  invocation_program,
  account_home,
  session_environment,
  field_values,
  offer_values,
}:
{
  user_name,
  offers,
}:
let
  inherit (builtins) attrNames filter map;
  inherit (packages) lib writeText;
  inherit (lib) concatMapStrings optional;
  home = account_home user_name;
  home_path = path: "${home}/${path}";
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
  search_variable = name: value: {
    inherit name value;
    separator = ":";
  };
  platform_record = {
    path = [ "platform" ];
    variables = [
      (search_variable "PATH" "\${PATH}")
      (search_variable "XDG_DATA_DIRS" "/usr/local/share:/usr/share")
    ];
  };
  environment_value = session_environment (
    map variable_record offers ++ [ platform_record ]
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
  profile_path = ".profile";
  environment_path = value: value.session.environment_path or null;
  offer_presence = offers != [ ];
  environment_paths =
    optional offer_presence profile_path
    ++ filter (path: path != null) (map environment_path home_values);
  environment_file = path: {
    inherit path;
    source = "${environment}";
    mode = "0644";
  };
  environment_files = map environment_file environment_paths;
  links = field_values [ "links" ] home_values;
  link_entries = map link_entry links;
  files = field_values [ "files" ] home_values ++ environment_files;
  file_entries = map file_entry files;
  entries = directory_entries ++ link_entries ++ file_entries;
  activation_invocations = field_values [ "activation" ] home_values;
  activation =
    if activation_invocations == [ ] then
      null
    else
      invocation_program.executable {
        name = "home-${user_name}-activation";
        invocations = activation_invocations;
      };
in
{
  inherit entries activation;
  session_environment = session_environment_text;
  inherit (environment_value) errors;
}
