{ cymenixos, ... }:
let
  inherit (builtins)
    elemAt
    filter
    genList
    head
    length
    match
    split
    ;
  inherit (cymenixos) filling type;
  linux_pam =
    cymenixos.tree.nodes."flavors/security/authentication/stack".adapters.linux_pam;
  stack_port = cymenixos.tree.ports.flavors.security.authentication.stack;
  text_packages = {
    inherit (cymenixos.packages) lib;
    elogind = "/elogind";
    gnome-keyring = "/gnome-keyring";
    linux-pam = "/linux-pam";
    pam_u2f = "/pam_u2f";
    turnstile = "/turnstile";
    util-linux.lastlog = "/lastlog";
    writeText = _: text: text;
    yubico-pam = "/yubico-pam";
  };
  text_pam = import ../. {
    cymenixos = cymenixos // {
      inherit (cymenixos.tree) ports;
      packages = text_packages;
    };
  };
  work =
    value:
    filling {
      type = stack_port.reception.structure;
      inherit value;
    };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = linux_pam.settings;
        inherit value;
      }
    );
  limit = {
    domain = "*";
    kind = "soft_limit";
    item = "nofile";
    value = "1024";
  };
  filled = filling {
    type = linux_pam.settings;
    value = { };
  };
  login_service = {
    name = "login";
    login_record = "retention";
  };
  factor = services: {
    kind = "u2f";
    kinds.u2f.key_file = "/etc/u2f_keys";
    inherit services;
  };
  contribution_record = contributions: index: {
    path = [ "contributor_${toString index}" ];
    value = work (elemAt contributions index);
  };
  contribution_records =
    contributions:
    genList (contribution_record contributions) (length contributions);
  record_value = record: record.value;
  implementation_outcome =
    stack_adapter: contributions:
    let
      records = contribution_records contributions;
    in
    stack_adapter.implementation {
      node = { };
      settings.limits = [ limit ];
      contributions = map record_value records;
      contribution_records = records;
    };
  lock_service.name = "hyprlock";
  lock_contribution.services = [ lock_service ];
  foreign_lock_contribution.services = [
    (lock_service // { session = null; })
  ];
  lock_collision = implementation_outcome text_pam [
    lock_contribution
    foreign_lock_contribution
  ];
  yielded = implementation_outcome linux_pam;
  text_files =
    contributions:
    (head (implementation_outcome text_pam contributions).contributions)
    .value.configuration_files;
  file_text =
    contributions: path:
    let
      path_presence = file: file.path == path;
    in
    (head (filter path_presence (text_files contributions))).source;
  file_paths = contributions: map (file: file.path) (text_files contributions);
  keyring_participant = phase: {
    kind = "keyring";
    kinds.keyring = { };
    inherit phase;
    services = [ "login" ];
  };
  registration = {
    kind = "session_registration";
    kinds.session_registration = { };
  };
  account_services = {
    kind = "account_services";
    kinds.account_services.daemon_service = "turnstiled";
  };
  session_work = [
    {
      services = [ login_service ];
      participants = [
        account_services
        (keyring_participant "authentication")
        (keyring_participant "credential_change")
        (keyring_participant "session")
      ];
      factors = [
        {
          kind = "yubico_otp";
          kinds.yubico_otp.identifiers = [
            "1"
            "2"
          ];
          services = [ "login" ];
          position = 2;
        }
        (factor [ "login" ] // { position = 1; })
      ];
    }
    { participants = [ registration ]; }
  ];
  login_text = file_text session_work "/etc/pam.d/login";
  factor_text =
    factor_value:
    file_text [
      {
        services = [ login_service ];
        factors = [ factor_value ];
      }
    ] "/etc/pam.d/login";
  first_line = text: head (split "\n" text);
  daemon_path_presence = path: path == "/etc/pam.d/turnstiled";
  lock_path_presence = path: path == "/etc/pam.d/hyprlock";
  pam_module = name: "/linux-pam/lib/security/${name}.so";
  unix_module = pam_module "pam_unix";
  limits_argument = "conf=/etc/security/limits.conf";
  limits_line = "session required ${pam_module "pam_limits"} ${limits_argument}";
  keyring_module = "/gnome-keyring/lib/security/pam_gnome_keyring.so";
  turnstile_module = "/turnstile/lib/security/pam_turnstile.so";
  yubico_module = "/yubico-pam/lib/security/pam_yubico.so";
  u2f_module = "/pam_u2f/lib/security/pam_u2f.so";
  u2f_line = "auth sufficient ${u2f_module} authfile=/etc/u2f_keys cue";
  passwd_text = file_text session_work "/etc/pam.d/passwd";
  passage_text = file_text [
    {
      services = [ (login_service // { admission.rule = "passage"; }) ];
      participants = [ registration ];
    }
  ] "/etc/pam.d/login";
  hierarchy = contributions: (head (yielded contributions).contributions).value;
  service_paths =
    contributions:
    map (file: file.path) (hierarchy contributions).configuration_files;
  service_source =
    contributions:
    let
      login_file = file: file.path == "/etc/pam.d/login";
      login_files = filter login_file (hierarchy contributions).configuration_files;
    in
    (head login_files).source;
  store_name = text: head (match "/nix/store/[a-z0-9]{32}-(.*)" text);
  plain = [ { services = [ login_service ]; } ];
  with_factor = [
    {
      services = [ login_service ];
      factors = [ (factor [ ]) ];
    }
  ];
  second_factor_stack = [
    {
      services = [ login_service ];
      factors = [ (factor [ "other_service" ]) ];
    }
  ];
  with_acceptance = [
    {
      services = [
        (
          login_service
          // {
            empty_password = "acceptance";
          }
        )
      ];
    }
  ];
  no_record = [ { services = [ { name = "login"; } ]; } ];
in
[
  {
    name = "linux_pam states no limit by default";
    outcome = filled.limits;
    expectation = [ ];
  }
  {
    name = "a limit with its domain, kind, item and value conforms";
    outcome = errors { limits = [ limit ]; };
    expectation = [ ];
  }
  {
    name = "a limit refuses a kind beside soft, hard and both";
    outcome = errors { limits = [ (limit // { kind = "medium_limit"; }) ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a limit without its item misses a field";
    outcome = errors {
      limits = [
        {
          domain = "*";
          kind = "hard_limit";
          value = "1";
        }
      ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "linux_pam contributes to the hierarchy alone";
    outcome =
      map (contribution: contribution.receiver.key)
        (yielded [ ]).contributions;
    expectation = [ "flavors.(flavor).base.hierarchy" ];
  }
  {
    name = "linux_pam without contributions places the files of the base services";
    outcome = service_paths [ ];
    expectation = [
      "/etc/security/pam_env.conf"
      "/etc/security/limits.conf"
      "/etc/pam.d/other"
      "/etc/pam.d/su"
      "/etc/pam.d/runuser"
      "/etc/pam.d/runuser-l"
      "/etc/pam.d/passwd"
      "/etc/pam.d/chsh"
      "/etc/pam.d/chfn"
    ];
  }
  {
    name = "a service of a contribution gets its own file after the base services";
    outcome = service_paths plain;
    expectation = [
      "/etc/security/pam_env.conf"
      "/etc/security/limits.conf"
      "/etc/pam.d/other"
      "/etc/pam.d/su"
      "/etc/pam.d/runuser"
      "/etc/pam.d/runuser-l"
      "/etc/pam.d/passwd"
      "/etc/pam.d/chsh"
      "/etc/pam.d/chfn"
      "/etc/pam.d/login"
    ];
  }
  {
    name = "the file pam_env.conf comes from the foreign code of the adapter";
    outcome = store_name (head (hierarchy [ ]).configuration_files).source;
    expectation = "pam_env.conf";
  }
  {
    name = "linux_pam hands the hierarchy the helper of the check of passwords";
    outcome = map (program: program.path) (hierarchy [ ]).privileged_programs;
    expectation = [ "/usr/bin/unix_chkpwd" ];
  }
  {
    name = "linux_pam makes no directory for the record of logins without a record";
    outcome = (hierarchy no_record).directories;
    expectation = [ ];
  }
  {
    name = "a service that retains the record of its logins gets the directory of lastlog";
    outcome = (hierarchy plain).directories;
    expectation = [ { path = "/var/lib/lastlog"; } ];
  }
  {
    name = "a factor for every service changes the stack of a service";
    outcome = service_source with_factor != service_source plain;
    expectation = true;
  }
  {
    name = "a factor for another service leaves the stack of a service as it is";
    outcome = service_source second_factor_stack == service_source plain;
    expectation = true;
  }
  {
    name = "a service that accepts the empty password changes its stack";
    outcome = service_source with_acceptance != service_source plain;
    expectation = true;
  }
  {
    name = "every service of a contribution adds one file";
    outcome =
      length (hierarchy plain).configuration_files
      - length (hierarchy [ ]).configuration_files;
    expectation = 1;
  }
  {
    name = "a service of passage gets a stack apart from one of the password";
    outcome =
      service_source plain == service_source [
        {
          services = [
            (login_service // { admission.rule = "passage"; })
          ];
        }
      ];
    expectation = false;
  }
  {
    name = "a passage of named accounts differs from a passage of every account";
    outcome =
      service_source [
        {
          services = [
            (login_service // { admission.rule = "passage"; })
          ];
        }
      ] == service_source [
        {
          services = [
            (
              login_service
              // {
                admission = {
                  rule = "passage";
                  accounts = [ "sddm" ];
                };
              }
            )
          ];
        }
      ];
    expectation = false;
  }
  {
    name = "a service that refuses gets a stack apart from one of the password";
    outcome =
      service_source plain == service_source [
        {
          services = [
            (login_service // { admission.rule = "refusal"; })
          ];
        }
      ];
    expectation = false;
  }
  {
    name = "the factors of a service come in the order of their position before its password";
    outcome = login_text;
    expectation = ''
      ${u2f_line}
      auth sufficient ${yubico_module} mode=client id=1,2
      auth required ${unix_module} try_first_pass
      auth optional ${keyring_module}
      account required ${unix_module}
      password required ${unix_module} nullok yescrypt shadow
      password optional ${keyring_module} use_authtok
      session required ${unix_module}
      session required ${pam_module "pam_env"}
      session required ${pam_module "pam_loginuid"}
      session required /lastlog/lib/security/pam_lastlog2.so silent
      ${limits_line}
      session optional /elogind/lib/security/pam_elogind.so
      session optional ${turnstile_module}
      session optional ${keyring_module} auto_start
    '';
  }
  {
    name = "no service of the stack reads a variable of a home";
    outcome = length (split "conffile" passage_text);
    expectation = 1;
  }
  {
    name = "a factor of u2f is pam_u2f with the file of its keys and the cue";
    outcome = first_line (factor_text (factor [ ]));
    expectation = u2f_line;
  }
  {
    name = "a challenge response of yubico otp passes its mode and no identifier";
    outcome = first_line (factor_text {
      kind = "yubico_otp";
      kinds.yubico_otp = {
        mode = "challenge_response";
        identifiers = [ "1" ];
      };
    });
    expectation = "auth sufficient ${yubico_module} mode=challenge-response";
  }
  {
    name = "a service that opens no login session receives no participant of the session";
    outcome = passwd_text;
    expectation = ''
      auth required ${unix_module} try_first_pass
      account required ${unix_module}
      password required ${unix_module} nullok yescrypt shadow
      session required ${unix_module}
      session required ${pam_module "pam_env"}
      ${limits_line}
    '';
  }
  {
    name = "the account services give the service of their daemon a stack of its own";
    outcome = file_text session_work "/etc/pam.d/turnstiled";
    expectation = ''
      auth sufficient ${pam_module "pam_rootok"}
      session required ${pam_module "pam_env"}
      session required ${turnstile_module} turnstiled
      ${limits_line}
    '';
  }
  {
    name = "two participants of the account services with one daemon give it one file";
    outcome = length (
      filter daemon_path_presence (file_paths [
        {
          participants = [
            account_services
            account_services
          ];
        }
      ])
    );
    expectation = 1;
  }
  {
    name = "without the account services no service of a daemon gets a file";
    outcome = file_paths [ ] == file_paths [ { participants = [ registration ]; } ];
    expectation = true;
  }
  {
    name = "a service that several contributors state alike becomes one service";
    outcome = length (
      filter lock_path_presence (file_paths [
        lock_contribution
        lock_contribution
      ])
    );
    expectation = 1;
  }
  {
    name = "a service that two contributors state differently is an error that names both";
    outcome = lock_collision.errors;
    expectation = [
      {
        variant = "contribution_collision";
        path = [
          "services"
          "hyprlock"
        ];
        contributors = [
          [ "contributor_0" ]
          [ "contributor_1" ]
        ];
      }
    ];
  }
  {
    name = "a collision of services leaves the stack without contributions";
    outcome = lock_collision ? contributions;
    expectation = false;
  }
  {
    name = "a service that combines its factors with its password requires both";
    outcome = first_line (
      file_text [
        {
          services = [ (login_service // { factor_combination = "conjunction"; }) ];
          factors = [ (factor [ ]) ];
        }
      ] "/etc/pam.d/login"
    );
    expectation = "auth required ${u2f_module} authfile=/etc/u2f_keys cue";
  }
  {
    name = "a service that requires a factor no factor applies to is a factor absence";
    outcome =
      map (error: error.variant)
        (implementation_outcome text_pam [
          {
            services = [ (login_service // { factor_combination = "conjunction"; }) ];
            factors = [ (factor [ "other_service" ]) ];
          }
        ]).errors;
    expectation = [ "factor_absence" ];
  }
  {
    name = "runuser --login opens a login session, which the account services join";
    outcome =
      let
        text = file_text [
          { participants = [ account_services ]; }
        ] "/etc/pam.d/runuser-l";
      in
      length (split "pam_turnstile" text);
    expectation = 3;
  }
  {
    name = "runuser without --login opens no login session";
    outcome =
      let
        text = file_text [
          { participants = [ account_services ]; }
        ] "/etc/pam.d/runuser";
      in
      length (split "pam_turnstile" text);
    expectation = 1;
  }
]
