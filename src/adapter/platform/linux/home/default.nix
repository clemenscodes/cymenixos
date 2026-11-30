{
  core,
  packages,
  plan_file,
  transition_program,
  account_home,
  state_path,
  profile_path,
  environment_path,
  session_environment,
}:
{
  user_name,
  contribution_records,
}:
let
  inherit (builtins) attrNames toJSON;
  inherit (packages)
    buildEnv
    lib
    linkFarm
    writeText
    ;
  inherit (lib) concatMapStrings;
  inherit (core.module_system.contribution) values;
  inherit (core.process) program_step;
  home = account_home user_name;
  home_path = path: "${home}/${path}";
  profile = buildEnv {
    name = "home-${user_name}-programs";
    paths = values [ "programs" ] contributions;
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
  environment_value = session_environment (
    map variable_record contribution_records
  );
  variable_line =
    name:
    let
      variable_value = environment_value.variables.${name};
      written_value = environment_value.escaped_value variable_value;
    in
    "${name} DEFAULT=\"${written_value}\"\n";
  variable_names = attrNames environment_value.variables;
  session_environment_text = concatMapStrings variable_line variable_names;
  environment = writeText "environment" session_environment_text;
  environment_file = {
    path = environment_path;
    source = "${environment}";
    mode = "0644";
  };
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
  files = values [ "files" ] contributions ++ [ environment_file ];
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
    program_step "placement" "${transition_program}/bin/cymenixos"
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
in
{
  inherit
    entries
    profile
    plan
    ;
  session_environment = session_environment_text;
  inherit (environment_value) errors;
  generation = linkFarm "home-${user_name}" [
    {
      name = "activation";
      path = activation;
    }
    record_entry
    {
      name = "profile";
      path = profile;
    }
  ];
}
