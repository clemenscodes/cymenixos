{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    elemAt
    filter
    genList
    head
    length
    match
    removeAttrs
    split
    ;
  inherit (cymenixos) filling type;
  linux_pam =
    cymenixos.tree.nodes."flavors/security/authentication/stack".adapters.linux_pam;
  stack_port = cymenixos.tree.ports.flavors.security.authentication.stack;
  text_packages = {
    inherit (cymenixos.packages) lib;
    linux-pam = "/linux-pam";
    util-linux.lastlog = "/lastlog";
    writeText = _: text: text;
    libpwquality.lib = "/libpwquality";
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
      type = cymenixos.linux.structures.channels.authentication;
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
    purpose = "console_login";
    login_record = true;
  };
  keyring_module = "/gnome-keyring/lib/security/pam_gnome_keyring.so";
  rundir_module = "/pam_rundir/lib/security/pam_rundir.so";
  registration_module = "/elogind/lib/security/pam_elogind.so";
  yubico_module = "/yubico-pam/lib/security/pam_yubico.so";
  u2f_module = "/pam_u2f/lib/security/pam_u2f.so";
  factor = purposes: {
    inherit purposes;
    modules.pam = {
      path = u2f_module;
      arguments = [ "authfile=/etc/u2f_keys" ];
    };
  };
  yubico_factor = {
    purposes = [ "console_login" ];
    modules.pam = {
      path = yubico_module;
      arguments = [
        "mode=client"
        "id=1"
        "authfile=/etc/yubikey_mappings"
      ];
    };
  };
  keyring_arguments = {
    authentication = [ ];
    credential_change = [ "use_authtok" ];
    session = [ "auto_start" ];
  };
  offer_record = stack_values: index: {
    path = [ "provider_${toString index}" ];
    value = work (elemAt stack_values index);
  };
  offer_records =
    stack_values: genList (offer_record stack_values) (length stack_values);
  filled_node =
    value:
    filling {
      type = stack_port.settings;
      inherit value;
    };
  filled_settings =
    value:
    filling {
      type = linux_pam.settings;
      value = {
        limits = [ limit ];
      }
      // value;
    };
  declared_outcome =
    {
      node,
      settings,
      offers ? [ ],
    }:
    stack_adapter: stack_values:
    stack_adapter.implementation {
      node = filled_node node;
      settings = filled_settings settings;
      dependencies.realizations.authentication = offer_records stack_values ++ offers;
    };
  implementation_outcome = declared_outcome {
    node = { };
    settings = { };
  };
  lock_service.name = "hyprlock";
  lock_work.services = [ lock_service ];
  foreign_lock_work.services = [
    (lock_service // { session = null; })
  ];
  lock_collision = implementation_outcome text_pam [
    lock_work
    foreign_lock_work
  ];
  yielded = implementation_outcome linux_pam;
  text_files =
    stack_values:
    (head (implementation_outcome text_pam stack_values).interface.realization.root)
    .configuration_files;
  file_text =
    stack_values: path:
    let
      path_presence = file: file.path == path;
    in
    (head (filter path_presence (text_files stack_values))).source;
  file_paths = stack_values: map (file: file.path) (text_files stack_values);
  keyring_participant = phase: {
    kind = "keyring";
    modules.pam = {
      path = keyring_module;
      arguments = keyring_arguments.${phase};
    };
    inherit phase;
    purposes = [ "console_login" ];
  };
  registration = {
    kind = "session_registration";
    modules.pam.path = registration_module;
  };
  runtime_directory = {
    kind = "runtime_directory";
    modules.pam.path = rundir_module;
  };
  session_work = [
    {
      services = [ login_service ];
      participants = [
        runtime_directory
        (keyring_participant "authentication")
        (keyring_participant "credential_change")
        (keyring_participant "session")
      ];
      factors = [
        (factor [ "console_login" ])
        yubico_factor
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
  lock_path_presence = path: path == "/etc/pam.d/hyprlock";
  pam_module = name: "/linux-pam/lib/security/${name}.so";
  unix_module = pam_module "pam_unix";
  limits_argument = "conf=/etc/security/limits.conf";
  limits_line = "session required ${pam_module "pam_limits"} ${limits_argument}";
  u2f_line = "auth sufficient ${u2f_module} authfile=/etc/u2f_keys";
  passwd_text = file_text session_work "/etc/pam.d/passwd";
  passage_text = file_text [
    {
      services = [ (login_service // { admission.rule = "passage"; }) ];
      participants = [ registration ];
    }
  ] "/etc/pam.d/login";
  root_work =
    stack_values: head (yielded stack_values).interface.realization.root;
  service_paths =
    stack_values:
    map (file: file.path) (root_work stack_values).configuration_files;
  service_source =
    stack_values:
    let
      login_file = file: file.path == "/etc/pam.d/login";
      login_files = filter login_file (root_work stack_values).configuration_files;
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
      factors = [ (factor [ "remote_login" ]) ];
    }
  ];
  with_acceptance = [
    {
      services = [
        (
          login_service
          // {
            empty_password = true;
          }
        )
      ];
    }
  ];
  no_record = [ { services = [ { name = "login"; } ]; } ];
  declared_text =
    declaration: stack_values: path:
    let
      outcome = declared_outcome declaration text_pam stack_values;
      files = (head outcome.interface.realization.root).configuration_files;
      path_presence = file: file.path == path;
    in
    (head (filter path_presence files)).source;
  node_text =
    node:
    declared_text {
      inherit node;
      settings = { };
    } plain "/etc/pam.d/login";
  node_lines =
    node: filter (line: line != "" && line != [ ]) (split "\n" (node_text node));
  lockout_declaration = {
    attempts = 5;
    interval.milliseconds = 60000;
    duration.milliseconds = 300000;
  };
  lockout_arguments = "deny=5 fail_interval=60 unlock_time=300";
  faillock_module = pam_module "pam_faillock";
  delay_declaration.delay.milliseconds = 500;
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
    name = "linux_pam offers its realization in the channel root alone";
    outcome = attrNames (yielded [ ]).interface.realization;
    expectation = [ "root" ];
  }
  {
    name = "linux_pam without offers places the files of the base services";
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
    name = "a service of a offer gets its own file after the base services";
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
    outcome = store_name (head (root_work [ ]).configuration_files).source;
    expectation = "pam_env.conf";
  }
  {
    name = "linux_pam offers the root the helper of the check of passwords";
    outcome = map (program: program.path) (root_work [ ]).privileged_programs;
    expectation = [ "/usr/bin/unix_chkpwd" ];
  }
  {
    name = "linux_pam makes no directory for the record of logins without a record";
    outcome = (root_work no_record).directories;
    expectation = [ ];
  }
  {
    name = "a service that retains the record of its logins gets the directory of lastlog";
    outcome = (root_work plain).directories;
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
    name = "every service of a offer adds one file";
    outcome =
      length (root_work plain).configuration_files
      - length (root_work [ ]).configuration_files;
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
    name = "the factors of a service come in the order they arrive before its password";
    outcome = login_text;
    expectation = ''
      ${u2f_line}
      auth sufficient ${yubico_module} mode=client id=1 authfile=/etc/yubikey_mappings
      auth required ${unix_module} try_first_pass
      auth optional ${keyring_module}
      account required ${unix_module}
      password required ${unix_module} yescrypt shadow
      password optional ${keyring_module} use_authtok
      session required ${unix_module}
      session required ${pam_module "pam_env"}
      session required ${pam_module "pam_loginuid"}
      session required /lastlog/lib/security/pam_lastlog2.so
      ${limits_line}
      session optional /elogind/lib/security/pam_elogind.so
      session optional ${rundir_module}
      session optional ${keyring_module} auto_start
    '';
  }
  {
    name = "no service of the stack reads a variable of a home";
    outcome = length (split "conffile" passage_text);
    expectation = 1;
  }
  {
    name = "a participant joins the stack with the module its provider offers";
    outcome =
      let
        foreign_keyring = keyring_participant "session" // {
          modules.pam.path = "/foreign_keyring/lib/security/pam_foreign.so";
        };
        text = file_text [
          {
            services = [ login_service ];
            participants = [ foreign_keyring ];
          }
        ] "/etc/pam.d/login";
      in
      length (
        split "session optional /foreign_keyring/lib/security/pam_foreign.so" text
      );
    expectation = 3;
  }
  {
    name = "a session environment joins the stack with the module and arguments it offers";
    outcome =
      let
        environment = {
          kind = "session_environment";
          modules.pam = {
            path = pam_module "pam_env";
            arguments = [
              "conffile=/etc/bus_environment"
              "readenv=0"
            ];
          };
        };
        text = file_text [
          {
            services = [ login_service ];
            participants = [ environment ];
          }
        ] "/etc/pam.d/login";
        environment_line =
          "session optional ${pam_module "pam_env"}"
          + " conffile=/etc/bus_environment readenv=0";
      in
      length (split environment_line text);
    expectation = 3;
  }
  {
    name = "a factor joins the stack with the module of pam and the arguments it offers";
    outcome = first_line (factor_text (factor [ ]));
    expectation = u2f_line;
  }
  {
    name = "a factor of a purpose joins the services of that purpose alone";
    outcome = map first_line [
      (factor_text (factor [ "console_login" ]))
      (factor_text (factor [ "elevation" ]))
    ];
    expectation = [
      u2f_line
      "auth required ${unix_module} try_first_pass"
    ];
  }
  {
    name = "the stack of pam states nothing beside its realization in its interface";
    outcome = removeAttrs (implementation_outcome text_pam [ ]).interface [
      "realization"
    ];
    expectation = { };
  }
  {
    name = "a factor without a module of pam is an error at its modules that names its provider";
    outcome =
      (implementation_outcome text_pam [
        {
          services = [ login_service ];
          factors = [
            (factor [ ])
            { modules.bsd_authentication.path = "/login_yubikey"; }
          ];
        }
      ]).errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "provider_0"
          "factors"
          1
          "modules"
        ];
        expectation = "a module of the interface pam";
        finding = "modules of the interfaces bsd_authentication";
      }
    ];
  }
  {
    name = "a participant without any module is an error at its modules";
    outcome =
      map (stated_error: stated_error.path)
        (implementation_outcome text_pam [
          {
            participants = [
              {
                kind = "runtime_directory";
                modules = { };
              }
            ];
          }
        ]).errors;
    expectation = [
      [
        "provider_0"
        "participants"
        0
        "modules"
      ]
    ];
  }
  {
    name = "a service that opens no login session receives no participant of the session";
    outcome = passwd_text;
    expectation = ''
      auth required ${unix_module} try_first_pass
      account required ${unix_module}
      password required ${unix_module} yescrypt shadow
      session required ${unix_module}
      session required ${pam_module "pam_env"}
      ${limits_line}
    '';
  }
  {
    name = "a service that several providers state alike becomes one service";
    outcome = length (
      filter lock_path_presence (file_paths [
        lock_work
        lock_work
      ])
    );
    expectation = 1;
  }
  {
    name = "a service that two providers state differently is an error that names both";
    outcome = lock_collision.errors;
    expectation = [
      {
        variant = "offer_collision";
        path = [
          "services"
          "hyprlock"
        ];
        providers = [
          [ "provider_0" ]
          [ "provider_1" ]
        ];
      }
    ];
  }
  {
    name = "a collision of services leaves the stack without realizations";
    outcome = lock_collision.interface ? realization;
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
    expectation = "auth required ${u2f_module} authfile=/etc/u2f_keys";
  }
  {
    name = "a service that requires a factor no factor applies to is a factor absence";
    outcome =
      map (error: error.variant)
        (implementation_outcome text_pam [
          {
            services = [ (login_service // { factor_combination = "conjunction"; }) ];
            factors = [ (factor [ "remote_login" ]) ];
          }
        ]).errors;
    expectation = [ "factor_absence" ];
  }
  {
    name = "runuser --login opens a login session, which the runtime directory joins";
    outcome =
      let
        text = file_text [
          { participants = [ runtime_directory ]; }
        ] "/etc/pam.d/runuser-l";
      in
      length (split "pam_rundir.so" text);
    expectation = 3;
  }
  {
    name = "runuser without --login opens no login session";
    outcome =
      let
        text = file_text [
          { participants = [ runtime_directory ]; }
        ] "/etc/pam.d/runuser";
      in
      length (split "pam_rundir.so" text);
    expectation = 1;
  }
  {
    name = "the stack locks no account out by default";
    outcome = (filled_node { }).lockout;
    expectation = null;
  }
  {
    name = "the stack states no delay after an error of a password by default";
    outcome = (filled_node { }).failure.delay;
    expectation = null;
  }
  {
    name = "the stack hashes a new password with yescrypt by default";
    outcome = (filled_node { }).password.hash.algorithm;
    expectation = "yescrypt";
  }
  {
    name = "the stack checks no quality of a new password by default";
    outcome = (filled_node { }).password.quality;
    expectation = null;
  }
  {
    name = "a declared quality checks a new password with pam_pwquality before pam_unix";
    outcome = filter (line: match "password .*" line != null) (node_lines {
      password.quality = {
        length.minimum = 12;
        classes.minimum = 3;
      };
    });
    expectation = [
      "password requisite /libpwquality/lib/security/pam_pwquality.so minlen=12 minclass=3"
      "password required ${unix_module} yescrypt shadow use_authtok"
    ];
  }
  {
    name = "the stack refuses an empty password at its change by default";
    outcome = (filled_node { }).password.emptiness;
    expectation = false;
  }
  {
    name = "a declared hash and the acceptance of an empty password reach the change";
    outcome = elemAt (node_lines {
      password = {
        emptiness = true;
        hash.algorithm = "sha512";
      };
    }) 2;
    expectation = "password required ${unix_module} nullok sha512 shadow";
  }
  {
    name = "a lockout surrounds the check of the password with pam_faillock";
    outcome = node_text { lockout = lockout_declaration; };
    expectation = ''
      auth required ${faillock_module} preauth ${lockout_arguments}
      auth [success=1 default=bad] ${unix_module} try_first_pass
      auth [default=die] ${faillock_module} authfail ${lockout_arguments}
      account required ${faillock_module}
      account required ${unix_module}
      password required ${unix_module} yescrypt shadow
      session required ${unix_module}
      session required ${pam_module "pam_env"}
      session required ${pam_module "pam_loginuid"}
      session required /lastlog/lib/security/pam_lastlog2.so
      ${limits_line}
    '';
  }
  {
    name = "a lockout of a fraction of a second is an error at its duration";
    outcome =
      map (stated_error: stated_error.path)
        (declared_outcome {
          node.lockout = lockout_declaration // {
            duration.milliseconds = 1500;
          };
          settings = { };
        } text_pam plain).errors;
    expectation = [
      [
        "lockout"
        "duration"
        "milliseconds"
      ]
    ];
  }
  {
    name = "a declared delay replaces the delays of pam_unix and pam_faillock";
    outcome = node_text {
      failure = delay_declaration;
      lockout = lockout_declaration;
    };
    expectation = ''
      auth optional ${pam_module "pam_faildelay"} delay=500000
      auth required ${faillock_module} preauth ${lockout_arguments} nodelay
      auth [success=1 default=bad] ${unix_module} try_first_pass nodelay
      auth [default=die] ${faillock_module} authfail ${lockout_arguments} nodelay
      account required ${faillock_module}
      account required ${unix_module}
      password required ${unix_module} yescrypt shadow
      session required ${unix_module}
      session required ${pam_module "pam_env"}
      session required ${pam_module "pam_loginuid"}
      session required /lastlog/lib/security/pam_lastlog2.so
      ${limits_line}
    '';
  }
  {
    name = "linux_pam displays the record of the last login by default";
    outcome = filled.login_record.display;
    expectation = true;
  }
  {
    name = "a record of the last login that is not displayed silences pam_lastlog2";
    outcome = elemAt (filter (line: line != "" && line != [ ]) (
      split "\n" (
        declared_text {
          node = { };
          settings.login_record.display = false;
        } plain "/etc/pam.d/login"
      )
    )) 6;
    expectation = "session required /lastlog/lib/security/pam_lastlog2.so silent";
  }
  {
    name = "the stack counts accounts from identifier 1000 on as ordinary by default";
    outcome = (filled_node { }).ordinary_account.identifier.minimum;
    expectation = 1000;
  }
  {
    name = "a declared minimum identifier reaches the condition of a passage";
    outcome = length (
      split "uid >= 500 quiet" (
        declared_text
          {
            node.ordinary_account.identifier.minimum = 500;
            settings = { };
          }
          [ { services = [ (login_service // { admission.rule = "passage"; }) ]; } ]
          "/etc/pam.d/login"
      )
    );
    expectation = 5;
  }
]
