{
  core,
  ports,
  packages,
  environment_path,
  ...
}:
let
  inherit (builtins)
    any
    attrNames
    concatMap
    concatStringsSep
    elem
    filter
    groupBy
    head
    sort
    ;
  inherit (packages)
    elogind
    gnome-keyring
    lib
    linux-pam
    pam_u2f
    turnstile
    util-linux
    writeText
    yubico-pam
    ;
  inherit (lib)
    concatMapStrings
    optional
    partition
    unique
    ;
  inherit (core.module_system.contribution) values;
  inherit (core.module_system)
    adapter
    contribution
    error
    structure
    type
    ;
  module_path = name: "${linux-pam}/lib/security/${name}.so";
  login_record_module = "${util-linux.lastlog}/lib/security/pam_lastlog2.so";
  turnstile_module = "${turnstile}/lib/security/pam_turnstile.so";
  factor_modules = {
    u2f = "${pam_u2f}/lib/security/pam_u2f.so";
    yubico_otp = "${yubico-pam}/lib/security/pam_yubico.so";
  };
  yubico_modes = {
    client = "client";
    challenge_response = "challenge-response";
  };
  u2f_arguments = settings: [
    "authfile=${settings.key_file}"
    "cue"
  ];
  yubico_otp_arguments =
    settings:
    let
      client_presence = settings.mode == "client";
      identifiers = concatStringsSep "," settings.identifiers;
      identifier_arguments = optional client_presence "id=${identifiers}";
    in
    [ "mode=${yubico_modes.${settings.mode}}" ] ++ identifier_arguments;
  factor_arguments = {
    u2f = u2f_arguments;
    yubico_otp = yubico_otp_arguments;
  };
  participant_modules = {
    keyring = "${gnome-keyring}/lib/security/pam_gnome_keyring.so";
    account_services = turnstile_module;
    session_registration = "${elogind}/lib/security/pam_elogind.so";
  };
  participant_arguments = {
    keyring = {
      authentication = [ ];
      credential_change = [ "use_authtok" ];
      session = [ "auto_start" ];
    };
    account_services.session = [ ];
    session_registration.session = [ ];
  };
  limit_kinds = {
    soft_limit = "soft";
    hard_limit = "hard";
    soft_and_hard_limit = "-";
  };
  limit_structure = structure "login limit" {
    domain = structure.field type.text { };
    kind = structure.field (type.enumeration (attrNames limit_kinds)) { };
    item = structure.field type.text { };
    value = structure.field type.text { };
  };
  base_services = [
    {
      name = "other";
      admission.rule = "refusal";
      session = null;
    }
    {
      name = "su";
      machine_authority = "passage";
      session = null;
    }
    {
      name = "runuser";
      machine_authority = "passage";
      session = null;
    }
    {
      name = "runuser-l";
      machine_authority = "passage";
      session = null;
    }
    {
      name = "passwd";
      session = null;
    }
    {
      name = "chsh";
      machine_authority = "passage";
      session = null;
    }
    {
      name = "chfn";
      machine_authority = "passage";
      session = null;
    }
  ];
  login_session = service: (service.session or "login") == "login";
  root_passage =
    service: (service.machine_authority or "authentication") == "passage";
  login_record = service: (service.login_record or "omission") == "retention";
  rootok_line = "auth sufficient ${module_path "pam_rootok"}";
  loginuid_line = "session required ${module_path "pam_loginuid"}";
  record_line = "session required ${login_record_module} silent";
  root_lines = service: optional (root_passage service) rootok_line;
  password_emptiness =
    service: (service.empty_password or "refusal") == "acceptance";
  empty_password_option =
    service: if password_emptiness service then " nullok" else "";
  login_lines = service: optional (login_session service) loginuid_line;
  record_lines = service: optional (login_record service) record_line;
  stages = {
    authentication = "auth";
    credential_change = "password";
    session = "session";
  };
  module_line =
    stage: control: module: arguments:
    concatStringsSep " " (
      [
        stage
        control
        module
      ]
      ++ arguments
    );
  factor_conjunction =
    service: (service.factor_combination or "alternative") == "conjunction";
  factor_control =
    service: if factor_conjunction service then "required" else "sufficient";
  factor_line =
    control: factor:
    let
      inherit (factor) kind;
      arguments = factor_arguments.${kind} factor.kinds.${kind};
    in
    module_line "auth" control factor_modules.${kind} arguments;
  participant_phase =
    participant: if participant.phase == null then "session" else participant.phase;
  participant_line =
    participant:
    let
      inherit (participant) kind;
      phase = participant_phase participant;
      stage = stages.${phase};
      module = participant_modules.${kind};
    in
    module_line stage "optional" module participant_arguments.${kind}.${phase};
  factor_order =
    earlier_factor: later_factor:
    (earlier_factor.position or 0) < (later_factor.position or 0);
  service_applicability =
    service: stack_module:
    let
      module_services = stack_module.services or [ ];
    in
    module_services == [ ] || elem service.name module_services;
  participant_applicability =
    service: phase: participant:
    participant_phase participant == phase
    && (phase != "session" || login_session service)
    && service_applicability service participant;
  line_presence = line: line != "";
  registration_presence = participant: participant.kind == "session_registration";
  daemon_presence = participant: participant.kind == "account_services";
  daemon_name = participant: participant.kinds.account_services.daemon_service;
  admission_rule = service: (service.admission or { }).rule or "password";
  admitted_accounts = service: (service.admission or { }).accounts or null;
  refusal_lines = stage: [
    "${stage} required ${module_path "pam_warn"}"
    "${stage} required ${module_path "pam_deny"}"
  ];
  refusal_stages = [
    "account"
    "auth"
    "password"
    "session"
  ];
  text_line = line: "${line}\n";
  refusal_stage_text =
    stage:
    let
      stage_lines = refusal_lines stage;
    in
    concatMapStrings text_line stage_lines;
  refusal_stack = concatMapStrings refusal_stage_text refusal_stages;
  condition_module = module_path "pam_succeed_if";
  account_condition =
    service:
    let
      accounts = admitted_accounts service;
      account_list = concatStringsSep ":" accounts;
    in
    if accounts == null then
      "${condition_module} uid >= 1000 quiet"
    else
      "${condition_module} quiet_success user in ${account_list}";
  unix_module = module_path "pam_unix";
  password_check_line =
    service:
    let
      empty_password = empty_password_option service;
    in
    "auth required ${unix_module} try_first_pass${empty_password}";
  account_lines = [ "account required ${unix_module}" ];
  password_line = "password required ${unix_module} nullok yescrypt shadow";
  password_lines = [ password_line ];
  environment_line = "session required ${module_path "pam_env"}";
  home_environment_arguments = [
    "readenv=0"
    "user_readenv=1"
    "user_envfile=${environment_path}"
  ];
  home_environment_line = concatStringsSep " " (
    [ environment_line ] ++ home_environment_arguments
  );
  home_environment_lines =
    service: optional (login_session service) home_environment_line;
  session_base_lines = [
    "session required ${unix_module}"
    environment_line
  ];
  limits_module = module_path "pam_limits";
  limits_argument = "conf=/etc/security/limits.conf";
  limits_line = "session required ${limits_module} ${limits_argument}";
  daemon_line = "session required ${turnstile_module} turnstiled";
  daemon_stack = concatMapStrings text_line [
    rootok_line
    environment_line
    daemon_line
    limits_line
  ];
  daemon_entry = name: {
    path = "/etc/pam.d/${name}";
    source = "${writeText "pam-${name}" daemon_stack}";
  };
  limit_line =
    login_limit:
    let
      inherit (login_limit)
        domain
        kind
        item
        value
        ;
    in
    "${domain} ${limit_kinds.${kind}} ${item} ${value}\n";
  service_entry_name = entry: entry.service.name;
  record_service_entries =
    record:
    let
      services = values [ "services" ] [ record.value ];
      contributed_entry = service: {
        inherit service;
        contributor = record.path;
      };
    in
    map contributed_entry services;
  service_collision_errors =
    name: entries:
    let
      reference = head entries;
      difference = entry: entry.service != reference.service;
      differing_entries = filter difference entries;
      collision_error =
        entry:
        error.collision.contribution {
          path = [
            "services"
            name
          ];
          contributors = [
            reference.contributor
            entry.contributor
          ];
        };
    in
    map collision_error differing_entries;
  record_directory = {
    path = "/var/lib/lastlog";
  };
in
adapter {
  port = ports.flavors.security.authentication.stack;
  name = "linux_pam";
  receivers = [ ports.flavors.base.hierarchy ];
  settings = structure "linux_pam" {
    limits = structure.list_field limit_structure;
  };
  implementation =
    {
      settings,
      contributions,
      contribution_records,
      ...
    }:
    let
      service_entries = concatMap record_service_entries contribution_records;
      service_groups = groupBy service_entry_name service_entries;
      service_names = unique (map service_entry_name service_entries);
      group_service = name: (head service_groups.${name}).service;
      contributed_services = map group_service service_names;
      group_errors = name: service_collision_errors name service_groups.${name};
      collision_errors = concatMap group_errors service_names;
      authentication_services = base_services ++ contributed_services;
      factors = sort factor_order (values [ "factors" ] contributions);
      received_participants = values [ "participants" ] contributions;
      participant_parts = partition registration_presence received_participants;
      participants = participant_parts.right ++ participant_parts.wrong;
      daemon_participants = filter daemon_presence participants;
      daemon_names = unique (map daemon_name daemon_participants);
      applicable_factors = service: filter (service_applicability service) factors;
      factor_lines =
        service:
        let
          control_line = factor_line (factor_control service);
        in
        concatStringsSep "\n" (map control_line (applicable_factors service));
      password_admission = service: admission_rule service == "password";
      factor_requirement =
        service:
        password_admission service
        && factor_conjunction service
        && applicable_factors service == [ ];
      factor_error =
        service:
        core.error.absence.factor {
          path = [
            "services"
            service.name
          ];
          service_name = service.name;
        };
      unrealized_services = filter factor_requirement authentication_services;
      factor_errors = map factor_error unrealized_services;
      stack_errors = collision_errors ++ factor_errors;
      participant_lines =
        service: phase:
        let
          applicability = participant_applicability service phase;
          applicable_participants = filter applicability participants;
        in
        concatStringsSep "\n" (map participant_line applicable_participants);
      stage_lines =
        early_lines: core_lines: late_lines:
        let
          lines = early_lines ++ core_lines ++ late_lines;
        in
        concatStringsSep "\n" (filter line_presence lines);
      session_core_lines =
        service:
        session_base_lines
        ++ login_lines service
        ++ record_lines service
        ++ [ limits_line ];
      passage_stack =
        service:
        let
          condition = account_condition service;
          ordinary_presence = admitted_accounts service == null;
          nologin_line = "auth requisite ${module_path "pam_nologin"}";
          auth_lines = optional ordinary_presence nologin_line ++ [
            "auth required ${condition}"
            "auth required ${module_path "pam_permit"}"
          ];
          condition_line = "account required ${condition}";
          passage_account_lines = [ condition_line ] ++ account_lines;
          deny_lines = [ "password required ${module_path "pam_deny"}" ];
          late_session_lines = [
            (participant_lines service "session")
          ]
          ++ home_environment_lines service;
          session_stage_lines = session_core_lines service;
        in
        ''
          ${stage_lines [ ] auth_lines [ ]}
          ${stage_lines [ ] passage_account_lines [ ]}
          ${stage_lines [ ] deny_lines [ ]}
          ${stage_lines [ ] session_stage_lines late_session_lines}
        '';
      adapter_stack =
        service:
        let
          check_lines = [ (password_check_line service) ];
          early_auth_lines = root_lines service ++ [ (factor_lines service) ];
          late_auth_lines = [ (participant_lines service "authentication") ];
          auth_lines = stage_lines early_auth_lines check_lines late_auth_lines;
          change_lines = participant_lines service "credential_change";
          late_password_lines = [ change_lines ];
          late_session_lines = [
            (participant_lines service "session")
          ]
          ++ home_environment_lines service;
          session_stage_lines = session_core_lines service;
        in
        ''
          ${auth_lines}
          ${stage_lines [ ] account_lines [ ]}
          ${stage_lines [ ] password_lines late_password_lines}
          ${stage_lines [ ] session_stage_lines late_session_lines}
        '';
      stack_texts = {
        password = adapter_stack;
        refusal = _: refusal_stack;
        passage = passage_stack;
      };
      service_text = service: stack_texts.${admission_rule service} service;
      service_entry = service: {
        path = "/etc/pam.d/${service.name}";
        source = "${writeText "pam-${service.name}" (service_text service)}";
      };
      record_presence = any login_record authentication_services;
      record_directories = optional record_presence record_directory;
      limit_file = writeText "limits.conf" (
        concatMapStrings limit_line settings.limits
      );
      hierarchy_contributions = [
        (contribution ports.flavors.base.hierarchy {
          privileged_programs = [
            {
              path = "/usr/bin/unix_chkpwd";
              source = "${linux-pam}/bin/unix_chkpwd";
            }
          ];
          directories = record_directories;
          configuration_files = [
            {
              path = "/etc/security/pam_env.conf";
              source = "${./foreign_code/pam_env.conf}";
            }
            {
              path = "/etc/security/limits.conf";
              source = "${limit_file}";
            }
          ]
          ++ map service_entry authentication_services
          ++ map daemon_entry daemon_names;
        })
      ];
    in
    if stack_errors == [ ] then
      { contributions = hierarchy_contributions; }
    else
      { errors = stack_errors; };
}
