{ cymenixos, ... }:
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
  inherit (cymenixos.packages)
    lib
    libpwquality
    linux-pam
    util-linux
    writeText
    ;
  inherit (lib)
    concatMapStrings
    optional
    optionals
    partition
    unique
    ;
  inherit (cymenixos.contribution) values;
  inherit (cymenixos)
    adapter
    contribution
    error
    ports
    structure
    type
    ;
  module_path = name: "${linux-pam}/lib/security/${name}.so";
  login_record_module = "${util-linux.lastlog}/lib/security/pam_lastlog2.so";
  yubico_modes = {
    client = "client";
    challenge_response = "challenge-response";
  };
  u2f_cues = {
    omission = [ ];
    display = [ "cue" ];
  };
  verification_values = {
    requirement = "1";
    omission = "0";
  };
  verification_arguments =
    name: verification:
    optional (verification != null)
      "${name}=${verification_values.${verification}}";
  u2f_arguments =
    settings:
    let
      inherit (settings) verification origin;
      origin_arguments = optional (origin != null) "origin=${origin}";
      account_passage = settings.unregistered_account == "passage";
      passage_arguments = optional account_passage "nouserok";
    in
    [ "authfile=${settings.key_file}" ]
    ++ u2f_cues.${settings.cue}
    ++ verification_arguments "pinverification" verification.pin
    ++ verification_arguments "userverification" verification.user
    ++ origin_arguments
    ++ passage_arguments;
  yubico_client_arguments =
    client:
    let
      server_list = concatStringsSep ";" client.servers;
      server_arguments = optional (client.servers != [ ]) "urllist=${server_list}";
    in
    [
      "id=${client.identifier}"
      "authfile=${client.key_file}"
    ]
    ++ server_arguments;
  yubico_otp_arguments =
    settings:
    let
      inherit (settings) client;
      client_arguments = optionals (client != null) (yubico_client_arguments client);
    in
    [ "mode=${yubico_modes.${settings.mode}}" ] ++ client_arguments;
  factor_arguments = {
    u2f = u2f_arguments;
    yubico_otp = yubico_otp_arguments;
  };
  stack_modules.session_environment = module_path "pam_env";
  participant_arguments = {
    keyring = {
      authentication = _: [ ];
      credential_change = _: [ "use_authtok" ];
      session = _: [ "auto_start" ];
    };
    runtime_directory.session = _: [ ];
    session_environment.session = settings: [
      "conffile=${settings.file}"
      "readenv=0"
    ];
    session_registration.session = _: [ ];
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
  record_arguments = {
    display = [ ];
    omission = [ "silent" ];
  };
  login_record_settings = structure "linux_pam login record" {
    display = structure.field (type.enumeration (attrNames record_arguments)) {
      default = "display";
    };
  };
  record_line =
    display:
    module_line "session" "required" login_record_module
      record_arguments.${display};
  root_lines = service: optional (root_passage service) rootok_line;
  password_emptiness =
    service: (service.empty_password or "refusal") == "acceptance";
  empty_password_arguments =
    service: optional (password_emptiness service) "nullok";
  login_lines = service: optional (login_session service) loginuid_line;
  record_lines =
    display: service: optional (login_record service) (record_line display);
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
    module_line "auth" control factor.module arguments;
  participant_phase =
    participant: if participant.phase == null then "session" else participant.phase;
  participant_line =
    participant:
    let
      inherit (participant) kind;
      phase = participant_phase participant;
      stage = stages.${phase};
      module = stack_modules.${kind} or participant.module;
    in
    module_line stage "optional" module (
      participant_arguments.${kind}.${phase} (participant.kinds.${kind} or { })
    );
  factor_order =
    first_factor: second_factor:
    (first_factor.position or 0) < (second_factor.position or 0);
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
    minimum: service:
    let
      accounts = admitted_accounts service;
      account_list = concatStringsSep ":" accounts;
    in
    if accounts == null then
      "${condition_module} uid >= ${toString minimum} quiet"
    else
      "${condition_module} quiet_success user in ${account_list}";
  unix_module = module_path "pam_unix";
  lockout_module = module_path "pam_faillock";
  delay_module = module_path "pam_faildelay";
  seconds = duration: toString (duration.milliseconds / 1000);
  delay_arguments = delay: optional (delay != null) "nodelay";
  lockout_arguments =
    { lockout, delay }:
    [
      "deny=${toString lockout.attempts}"
      "fail_interval=${seconds lockout.interval}"
      "unlock_time=${seconds lockout.duration}"
    ]
    ++ delay_arguments delay;
  lockout_line =
    stage: control: phase: protection:
    module_line stage control lockout_module (
      [ phase ] ++ lockout_arguments protection
    );
  delay_line =
    delay:
    let
      microseconds = toString (delay.milliseconds * 1000);
    in
    module_line "auth" "optional" delay_module [ "delay=${microseconds}" ];
  early_protection_lines =
    { lockout, delay }@protection:
    optional (delay != null) (delay_line delay)
    ++ optional (lockout != null) (
      lockout_line "auth" "required" "preauth" protection
    );
  password_check_lines =
    { lockout, delay }@protection:
    service:
    let
      lockout_presence = lockout != null;
      control = if lockout_presence then "[success=1 default=bad]" else "required";
      unix_arguments = [
        "try_first_pass"
      ]
      ++ empty_password_arguments service
      ++ delay_arguments delay;
      unix_line = module_line "auth" control unix_module unix_arguments;
      failure_line = lockout_line "auth" "[default=die]" "authfail" protection;
    in
    [ unix_line ] ++ optional lockout_presence failure_line;
  account_lines =
    lockout:
    optional (lockout != null) "account required ${lockout_module}"
    ++ [ "account required ${unix_module}" ];
  emptiness_arguments = {
    refusal = [ ];
    acceptance = [ "nullok" ];
  };
  quality_module = "${libpwquality.lib}/lib/security/pam_pwquality.so";
  quality_arguments =
    quality:
    let
      length_minimum = quality.length.minimum;
      class_minimum = quality.classes.minimum;
    in
    optional (length_minimum != null) "minlen=${toString length_minimum}"
    ++ optional (class_minimum != null) "minclass=${toString class_minimum}";
  password_lines =
    password:
    let
      inherit (password) emptiness hash quality;
      quality_presence = quality != null;
      quality_line = module_line "password" "requisite" quality_module (
        quality_arguments quality
      );
      authentication_token_arguments = optional quality_presence "use_authtok";
      arguments =
        emptiness_arguments.${emptiness}
        ++ [
          hash.algorithm
          "shadow"
        ]
        ++ authentication_token_arguments;
      unix_line = module_line "password" "required" unix_module arguments;
    in
    optional quality_presence quality_line ++ [ unix_line ];
  duration_error =
    name: duration:
    error.mismatch.type {
      path = [
        "lockout"
        name
        "milliseconds"
      ];
      expectation = "a duration of whole seconds";
      finding = "a duration of ${toString duration.milliseconds} milliseconds";
    };
  lockout_errors =
    lockout:
    let
      fraction_presence =
        name:
        let
          duration = lockout.${name};
        in
        duration.milliseconds / 1000 * 1000 != duration.milliseconds;
      fraction_names = filter fraction_presence [
        "interval"
        "duration"
      ];
      fraction_error = name: duration_error name lockout.${name};
    in
    if lockout == null then [ ] else map fraction_error fraction_names;
  environment_line = "session required ${module_path "pam_env"}";
  session_base_lines = [
    "session required ${unix_module}"
    environment_line
  ];
  limits_module = module_path "pam_limits";
  limits_argument = "conf=/etc/security/limits.conf";
  limits_line = "session required ${limits_module} ${limits_argument}";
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
    login_record = structure.field login_record_settings { default = { }; };
    limits = structure.list_field limit_structure;
  };
  implementation =
    {
      node,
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
        cymenixos.error.absence.factor {
          path = [
            "services"
            service.name
          ];
          service_name = service.name;
        };
      unrealized_services = filter factor_requirement authentication_services;
      factor_errors = map factor_error unrealized_services;
      inherit (node) lockout;
      protection = {
        inherit lockout;
        inherit (node.failure) delay;
      };
      stack_errors = collision_errors ++ factor_errors ++ lockout_errors lockout;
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
        ++ record_lines settings.login_record.display service
        ++ [ limits_line ];
      passage_stack =
        service:
        let
          condition = account_condition node.ordinary_account.identifier.minimum service;
          ordinary_presence = admitted_accounts service == null;
          nologin_line = "auth requisite ${module_path "pam_nologin"}";
          auth_lines = optional ordinary_presence nologin_line ++ [
            "auth required ${condition}"
            "auth required ${module_path "pam_permit"}"
          ];
          condition_line = "account required ${condition}";
          passage_account_lines = [ condition_line ] ++ account_lines null;
          deny_lines = [ "password required ${module_path "pam_deny"}" ];
          late_session_lines = [ (participant_lines service "session") ];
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
          check_lines = password_check_lines protection service;
          early_auth_lines =
            root_lines service
            ++ early_protection_lines protection
            ++ [ (factor_lines service) ];
          late_auth_lines = [ (participant_lines service "authentication") ];
          auth_lines = stage_lines early_auth_lines check_lines late_auth_lines;
          change_lines = participant_lines service "credential_change";
          late_password_lines = [ change_lines ];
          late_session_lines = [ (participant_lines service "session") ];
          session_stage_lines = session_core_lines service;
        in
        ''
          ${auth_lines}
          ${stage_lines [ ] (account_lines lockout) [ ]}
          ${stage_lines [ ] (password_lines node.password) late_password_lines}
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
          ++ map service_entry authentication_services;
        })
      ];
    in
    if stack_errors == [ ] then
      { contributions = hierarchy_contributions; }
    else
      { errors = stack_errors; };
}
