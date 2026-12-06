{
  core,
  packages,
  plan_file,
  account_home,
  state_path,
  profile_path,
  session_environment,
}:
{
  user_name,
  contribution_records,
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
  inherit (core.module_system.contribution) values;
  inherit (core.process) program_step;
  home = account_home user_name;
  home_path = path: "${home}/${path}";
  profile = buildEnv {
    name = "home-${user_name}-programs";
    paths = values [ "programs" ] contributions;
    postBuild = ''
      rm --recursive --force "$out/lib/systemd" "$out/share/systemd" "$out/etc/systemd"
    '';
  };
  profile_link = {
    path = profile_path;
    target = "${profile}";
  };
  record_value = contribution_record: contribution_record.value;
  contributions = map record_value contribution_records;
  variable_record = contribution_record: {
    inherit (contribution_record) path;
    variables =
      values
        [
          "session"
          "variables"
        ]
        [ contribution_record.value ];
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
  hierarchy_record = {
    path = [ "hierarchy" ];
    variables = [
      (search_variable "PATH" "\${PATH}")
      (search_variable "XDG_DATA_DIRS" "/usr/local/share:/usr/share")
    ];
  };
  environment_value = session_environment (
    [ profile_record ]
    ++ map variable_record contribution_records
    ++ [ hierarchy_record ]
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
    values [ "directories" ] contributions
  );
  links = values [ "links" ] contributions ++ [ profile_link ];
  link_entries = map link_entry links;
  files = values [ "files" ] contributions;
  file_entries = map file_entry files;
  entries = directory_entries ++ link_entries ++ file_entries;
  configuration_record = writeText "configuration.json" (toJSON entries);
  record_entry = {
    name = "configuration.json";
    path = configuration_record;
  };
  record = linkFarm "home-${user_name}-record" [ record_entry ];
  state_directory = home_path state_path;
  placement_step =
    program_step "placement" "${cymenixos}/bin/cymenixos"
      [
        "place"
        "${record}"
        state_directory
      ]
      [ ];
  succeeding_step =
    step:
    step
    // {
      predecessors = step.predecessors ++ [ "placement" ];
    };
  activation_steps = map succeeding_step (
    values [ "activation" "steps" ] contributions
  );
  plan.steps = [ placement_step ] ++ activation_steps;
  activation = plan_file.executable "activation" plan;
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
    plan
    ;
  session_environment = session_environment_text;
  inherit (environment_value) errors;
  generation = linkFarm "home-${user_name}" generation_entries;
}
