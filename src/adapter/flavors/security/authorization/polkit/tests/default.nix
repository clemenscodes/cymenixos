{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    head
    map
    match
    ;
  inherit (cymenixos) authentication permission;
  inherit (permission) condition resources;
  authorization = cymenixos.tree.nodes."flavors/security/authorization";
  inherit (authorization.adapters) polkit;
  acknowledgement = permission.acknowledgement.machine_authority;
  session_login.presence.account_program = "/active-account/bin/active-account";
  login_offer = {
    path = [ "login" ];
    entry_names = { };
    value = {
      device_marker = "uaccess";
      runtime_directory_creation = true;
    };
  };
  authorization_offer = value: {
    path = [ "provider" ];
    entry_names = { };
    inherit value;
  };
  outcome =
    {
      accounts ? { },
      service_accounts ? { },
      factors ? null,
      login ? session_login,
      authorization_values ? [ ],
    }:
    polkit.implementation {
      node = { inherit accounts service_accounts; };
      settings = cymenixos.filling {
        type = polkit.settings;
        value = { };
      };
      dependencies = {
        inherit factors login;
        realizations = {
          authorization = map authorization_offer authorization_values;
          login = [ login_offer ];
        };
      };
    };
  yielded = outcome { };
  value_for = channel: head yielded.interface.realization.${channel};
  root_work = value_for "root";
  init = value_for "services";
  store_name = text: head (match "/nix/store/[a-z0-9]{32}-(.*)" text);
  entry_path = entry: entry.path;
  service_name = service: service.name;
  error_variant = error: error.variant;
  present_reboot = permission.grant resources.power [ "reboot" ] {
    condition = condition.presence;
  };
  reboot_realization = {
    resource_name = "power";
    actions = [ "reboot" ];
    group = null;
    messages = [ ];
    elevation = null;
    action_identities = [ "org.freedesktop.login1.reboot" ];
  };
  reboot_values = [ { realizations = [ reboot_realization ]; } ];
  alice_outcome = outcome {
    accounts.alice.grants = [ present_reboot ];
    authorization_values = reboot_values;
  };
  guarded_administration =
    permission.grant resources.hypervisor [ "administer" ]
      {
        inherit acknowledgement;
        condition = condition.authentication (authentication.factor "phrase");
      };
  guarded_errors =
    entries:
    (outcome {
      accounts.clemens.grants = [ guarded_administration ];
      factors = { inherit entries; };
      authorization_values = [ { realizations = [ administration_realization ]; } ];
    }).errors;
  authority_grant = permission.grant resources.machine_authority [ "act" ] {
    inherit acknowledgement;
    condition = condition.disjunction [
      condition.origin_seat
      (condition.authentication (authentication.factor "phrase"))
    ];
  };
  present_audio = permission.grant resources.audio [ "use" ] {
    condition = condition.presence;
  };
  record_mechanisms = record: record.mechanisms;
  received_value = result: channel: head result.interface.realization.${channel};
  device_value = result: {
    mechanisms = map record_mechanisms result.interface.grants;
    inherit (received_value result "devices") access;
  };
  elevation_value = result: {
    mechanisms = map record_mechanisms result.interface.grants;
    inherit (received_value result "root") memberships;
  };
  elevation_realization = {
    resource_name = "machine_authority";
    actions = [ "act" ];
    group = null;
    messages = [ ];
    action_identities = [ ];
    elevation = {
      mechanism = permission.mechanism {
        name = "elevation";
        requirements = [ "authentication" ];
      };
      groups = {
        confirmation = "confirmation_group";
        conjunction = "conjunction_group";
        passage = "passage_group";
      };
    };
  };
  elevation_values = [ { realizations = [ elevation_realization ]; } ];
  open_authority = permission.grant resources.machine_authority [ "act" ] {
    inherit acknowledgement;
  };
  confirmed_authority = permission.grant resources.machine_authority [ "act" ] {
    inherit acknowledgement;
    condition = condition.authentication (authentication.factor "phrase");
  };
  joint_authority = permission.grant resources.machine_authority [ "act" ] {
    inherit acknowledgement;
    condition = condition.authentication (
      authentication.conjunction [
        (authentication.factor "phrase")
        (authentication.factor "token")
      ]
    );
  };
  seated_authority = permission.grant resources.machine_authority [ "act" ] {
    inherit acknowledgement;
    condition = condition.origin_seat;
  };
  public_tree = permission.resource.file_tree {
    name = "public";
    path = "/home/alice/public";
    owner = permission.owner.account "alice";
  };
  connection_message = {
    destination = "org.bluez";
    interface = "org.bluez.Device1";
    member = "Connect";
  };
  bluetooth_realization = {
    group = null;
    elevation = null;
    action_identities = [ ];
    resource_name = "bluetooth";
    actions = [ "use" ];
    messages = [ connection_message ];
  };
  bluetooth_values = [ { realizations = [ bluetooth_realization ]; } ];
  hypervisor_realization = {
    group = null;
    messages = [ ];
    elevation = null;
    resource_name = "hypervisor";
    actions = [ "use" ];
    action_identities = [ "org.example.hypervisor.connect" ];
  };
  administration_realization = hypervisor_realization // {
    actions = [ "administer" ];
    action_identities = [ "org.example.hypervisor.manage" ];
  };
  hypervisor_use = permission.grant resources.hypervisor [ "use" ] { };
  identity_arguments = {
    accounts.alice.grants = [ hypervisor_use ];
    authorization_values = [ { realizations = [ hypervisor_realization ]; } ];
  };
  identity_outcome = outcome identity_arguments;
  text_polkit = import ../. {
    cymenixos = cymenixos // {
      inherit (cymenixos.tree) ports;
      packages = cymenixos.packages // {
        writeText = _: text: text;
      };
    };
  };
  identity_text_outcome = text_polkit.implementation {
    node = {
      inherit (identity_arguments) accounts;
      service_accounts = { };
    };
    settings.confirmation.retention = false;
    dependencies = {
      factors = null;
      login = session_login;
      realizations = {
        authorization = map authorization_offer identity_arguments.authorization_values;
        login = [ login_offer ];
      };
    };
  };
  scheduling_realization = {
    group = null;
    messages = [ ];
    elevation = null;
    resource_name = "realtime_scheduling";
    actions = [ "use" ];
    action_identities = [ "org.freedesktop.RealtimeKit1.acquire-real-time" ];
  };
  scheduling_arguments = {
    accounts.alice.grants = [
      (permission.grant resources.realtime_scheduling [ "use" ] { })
    ];
    authorization_values = [ { realizations = [ scheduling_realization ]; } ];
  };
  scheduling_outcome =
    let
      inherit (scheduling_arguments) accounts authorization_values;
    in
    text_polkit.implementation {
      node = {
        inherit accounts;
        service_accounts = { };
      };
      settings.confirmation.retention = false;
      dependencies = {
        factors = null;
        login = session_login;
        realizations = {
          authorization = map authorization_offer authorization_values;
          login = [ login_offer ];
        };
      };
    };
  scheduling_root_work = received_value scheduling_outcome "root";
  scheduling_rules = (head scheduling_root_work.configuration_files).source;
  identity_root_work = received_value identity_text_outcome "root";
  identity_rules = (head identity_root_work.configuration_files).source;
  bus_value = result: {
    mechanisms = map record_mechanisms result.interface.grants;
    inherit (received_value result "bus") access;
  };
  docker_realization = {
    messages = [ ];
    elevation = null;
    action_identities = [ ];
    resource_name = "container_engine";
    actions = [ "administer" ];
    group = "docker";
  };
  docker_administration = permission.grant resources.container_engine [
    "administer"
  ] { inherit acknowledgement; };
  capability_need = permission.need {
    principal = permission.principal.service_account "sunshine";
    resource = resources.container_engine;
    actions = [ "administer" ];
    mechanisms = [ "capability" ];
  };
  sunshine_need = permission.need {
    principal = permission.principal.service_account "sunshine";
    resource = resources.hypervisor;
    actions = [ "administer" ];
  };
  need_value = {
    needs = [ sunshine_need ];
    realizations = [ administration_realization ];
  };
in
[
  {
    name = "polkit requests a confirmation for every action by default";
    outcome =
      (cymenixos.filling {
        type = polkit.settings;
        value = { };
      }).confirmation.retention;
    expectation = false;
  }
  {
    name = "polkit offers its realization in five channels";
    outcome = attrNames yielded.interface.realization;
    expectation = [
      "authentication"
      "bus"
      "devices"
      "root"
      "services"
    ];
  }
  {
    name = "polkit without grants yields no error";
    outcome = yielded.errors;
    expectation = [ ];
  }
  {
    name = "polkit starts its daemon as a service of the init";
    outcome = map service_name init.services;
    expectation = [ "polkit" ];
  }
  {
    name = "polkit starts once the bus runs and is ready once its name has an owner on the bus";
    outcome =
      let
        service = head init.services;
      in
      {
        dependencies = map (port: port.key) service.dependencies;
        inherit (service.readiness) variant bus_name;
      };
    expectation = {
      dependencies = [ "flavors.(flavor).services.message_bus" ];
      variant = "bus_name";
      bus_name = "org.freedesktop.PolicyKit1";
    };
  }
  {
    name = "the daemon of polkit runs without debugging";
    outcome =
      map (argument: argument.text)
        (head init.services).invocation.arguments;
    expectation = [ "--no-debug" ];
  }
  {
    name = "the rules of the grants live in the rules directory";
    outcome = map entry_path root_work.configuration_files;
    expectation = [ "/etc/polkit-1/rules.d/10-grants.rules" ];
  }
  {
    name = "the file of the rules of the grants is named 10-grants.rules";
    outcome = map (file: store_name file.source) root_work.configuration_files;
    expectation = [ "10-grants.rules" ];
  }
  {
    name = "the interface records a grant with its condition and its mechanism";
    outcome = alice_outcome.interface.grants;
    expectation = [
      {
        principal = permission.principal.account "alice";
        resource_name = "power";
        kind_name = "power";
        actions = [ "reboot" ];
        condition_description = "in an active local session";
        role_name = null;
        mechanisms = [ "polkit_rule" ];
      }
    ];
  }
  {
    name = "presence without a login that knows the session is an enforcement absence";
    outcome =
      map error_variant
        (outcome {
          accounts.alice.grants = [ present_reboot ];
          authorization_values = reboot_values;
          login = null;
        }).errors;
    expectation = [ "enforcement_absence" ];
  }
  {
    name = "an authentication inside a disjunction is an enforcement absence";
    outcome =
      map (error: error.condition_variant)
        (outcome {
          accounts.clemens.grants = [ authority_grant ];
          factors.entries.phrase = { };
        }).errors;
    expectation = [ "authentication" ];
  }
  {
    name = "a resource no mechanism of polkit governs is a mechanism absence";
    outcome =
      map error_variant
        (outcome {
          accounts.alice.grants = [
            (permission.grant resources.container_engine [ "use" ] { })
          ];
        }).errors;
    expectation = [ "mechanism_absence" ];
  }
  {
    name = "a grant of power that no adapter realizes is a mechanism absence";
    outcome =
      map error_variant
        (outcome {
          accounts.alice.grants = [ present_reboot ];
        }).errors;
    expectation = [ "mechanism_absence" ];
  }
  {
    name = "the need of a service is a grant of its service account";
    outcome =
      map (record: record.principal)
        (outcome {
          service_accounts.sunshine = { inherit acknowledgement; };
          authorization_values = [ need_value ];
        }).interface.grants;
    expectation = [ (permission.principal.service_account "sunshine") ];
  }
  {
    name = "a need its service realizes itself retains the mechanisms it names";
    outcome =
      map record_mechanisms
        (outcome {
          service_accounts.sunshine = { inherit acknowledgement; };
          authorization_values = [ { needs = [ capability_need ]; } ];
        }).interface.grants;
    expectation = [ [ "capability" ] ];
  }
  {
    name = "a grant a realization covers joins the group of the realization";
    outcome = elevation_value (outcome {
      accounts.clemens.grants = [ docker_administration ];
      authorization_values = [ { realizations = [ docker_realization ]; } ];
    });
    expectation = {
      mechanisms = [ [ "group" ] ];
      memberships = [
        {
          group = "docker";
          account = "clemens";
        }
      ];
    };
  }
  {
    name = "an action no realization covers stays a mechanism absence";
    outcome =
      map (error: error.action_name)
        (outcome {
          accounts.alice.grants = [
            (permission.grant resources.container_engine [ "use" ] { })
          ];
          authorization_values = [ { realizations = [ docker_realization ]; } ];
        }).errors;
    expectation = [ "use" ];
  }
  {
    name = "a condition on a grant a group realizes is an enforcement absence";
    outcome =
      map (error: error.mechanism_name)
        (outcome {
          accounts.clemens.grants = [
            (permission.grant resources.container_engine [ "administer" ] {
              inherit acknowledgement;
              condition = condition.presence;
            })
          ];
          authorization_values = [ { realizations = [ docker_realization ]; } ];
        }).errors;
    expectation = [ "group" ];
  }
  {
    name = "a grant a realization of messages covers is an access to the bus";
    outcome = bus_value (outcome {
      accounts.alice.grants = [
        (permission.grant resources.bluetooth [ "use" ] { })
      ];
      authorization_values = bluetooth_values;
    });
    expectation = {
      mechanisms = [ [ "bus_policy" ] ];
      access = [
        {
          accounts = [ "alice" ];
          messages = [ connection_message ];
        }
      ];
    };
  }
  {
    name = "a condition on a grant a policy of the bus realizes is an enforcement absence";
    outcome =
      map (error: error.mechanism_name)
        (outcome {
          accounts.alice.grants = [
            (permission.grant resources.bluetooth [ "use" ] {
              condition = condition.presence;
            })
          ];
          authorization_values = bluetooth_values;
        }).errors;
    expectation = [ "bus_policy" ];
  }
  {
    name = "an action of bluetooth no realization of messages covers is a mechanism absence";
    outcome =
      map (error: error.action_name)
        (outcome {
          accounts.alice.grants = [
            (permission.grant resources.bluetooth [ "administer" ] {
              inherit acknowledgement;
            })
          ];
          authorization_values = bluetooth_values;
        }).errors;
    expectation = [ "administer" ];
  }
  {
    name = "a flavor without a grant of the bus gives the bus no access";
    outcome = (value_for "bus").access;
    expectation = [ ];
  }
  {
    name = "a grant of a tree of files becomes its access through an acl";
    outcome =
      map record_mechanisms
        (outcome {
          accounts.bob.grants = [ (permission.grant public_tree [ "read" ] { }) ];
        }).interface.grants;
    expectation = [ [ "file_access_control_list" ] ];
  }
  {
    name = "a condition on a grant of a tree is an enforcement absence of the acl";
    outcome =
      map (error: error.mechanism_name)
        (outcome {
          accounts.bob.grants = [
            (permission.grant public_tree [ "read" ] {
              condition = condition.presence;
            })
          ];
        }).errors;
    expectation = [ "file_access_control_list" ];
  }
  {
    name = "every activation writes the acls of the trees";
    outcome = map (
      invocation: baseNameOf invocation.program
    ) (received_value yielded "root").phases.transition;
    expectation = [ "file-tree-access" ];
  }
  {
    name = "an unacknowledged escalation a service needs is an error";
    outcome =
      map error_variant
        (outcome {
          authorization_values = [ need_value ];
        }).errors;
    expectation = [ "acknowledgement_absence" ];
  }
  {
    name = "a grant of the realtime scheduling is a rule of polkit in any session";
    outcome = map record_mechanisms (outcome scheduling_arguments).interface.grants;
    expectation = [ [ "polkit_rule" ] ];
  }
  {
    name = "a offered realization of the realtime scheduling reaches the rules of polkit";
    outcome = match ".*acquire-real-time.*" scheduling_rules != null;
    expectation = true;
  }
  {
    name = "a grant of the realtime scheduling that no adapter realizes is an absence";
    outcome =
      map error_variant
        (outcome {
          inherit (scheduling_arguments) accounts;
        }).errors;
    expectation = [ "mechanism_absence" ];
  }
  {
    name = "a device grant without a condition is a group of the device manager";
    outcome = device_value (outcome {
      accounts.alice.grants = [
        (permission.grant resources.hardware_virtualization [ "use" ] { })
      ];
    });
    expectation = {
      mechanisms = [ [ "device_group" ] ];
      access = [
        {
          kind_name = "hardware_virtualization";
          accounts = [ "alice" ];
        }
      ];
    };
  }
  {
    name = "a device grant bound to presence names the marker of the login";
    outcome = device_value (outcome {
      accounts.alice.grants = [ present_audio ];
    });
    expectation = {
      mechanisms = [ [ "session_access_control_list" ] ];
      access = [
        {
          kind_name = "audio";
          session_marker = "uaccess";
        }
      ];
    };
  }
  {
    name = "a device grant bound to presence without a session is an enforcement absence";
    outcome =
      map (error: error.mechanism_name)
        (outcome {
          accounts.alice.grants = [ present_audio ];
          login.presence = null;
        }).errors;
    expectation = [ "session_access_control_list" ];
  }
  {
    name = "a device grant bound to an origin is an enforcement absence";
    outcome =
      map (error: error.condition_variant)
        (outcome {
          accounts.alice.grants = [
            (permission.grant resources.audio [ "use" ] {
              condition = condition.origin_seat;
            })
          ];
        }).errors;
    expectation = [ "origin_seat" ];
  }
  {
    name = "the machine authority without an authentication joins the passage";
    outcome = elevation_value (outcome {
      accounts.alice.grants = [ open_authority ];
      authorization_values = elevation_values;
    });
    expectation = {
      mechanisms = [
        [
          "polkit_rule"
          "elevation"
        ]
      ];
      memberships = [
        {
          group = "passage_group";
          account = "alice";
        }
      ];
    };
  }
  {
    name = "the machine authority with an authentication joins the confirmation";
    outcome =
      (elevation_value (outcome {
        accounts.clemens.grants = [ confirmed_authority ];
        factors.entries.phrase = { };
        authorization_values = elevation_values;
      })).memberships;
    expectation = [
      {
        group = "confirmation_group";
        account = "clemens";
      }
    ];
  }
  {
    name = "the machine authority with a conjunction of factors joins the conjunction";
    outcome =
      (elevation_value (outcome {
        accounts.clemens.grants = [ joint_authority ];
        factors.entries = {
          phrase = { };
          token = { };
        };
        authorization_values = elevation_values;
      })).memberships;
    expectation = [
      {
        group = "conjunction_group";
        account = "clemens";
      }
    ];
  }
  {
    name = "a rule whose condition joins factors makes polkit-1 require a factor";
    outcome =
      let
        joint_outcome = outcome {
          accounts.clemens.grants = [ joint_authority ];
          factors.entries = {
            phrase = { };
            token = { };
          };
        };
        stack_value = received_value joint_outcome "authentication";
      in
      map (service: service.factor_combination) stack_value.services;
    expectation = [ "conjunction" ];
  }
  {
    name = "an origin the elevation cannot test is an enforcement absence of it";
    outcome =
      map (error: error.mechanism_name)
        (outcome {
          accounts.clemens.grants = [ seated_authority ];
          authorization_values = elevation_values;
        }).errors;
    expectation = [ "elevation" ];
  }
  {
    name = "polkit offers the root the helper and pkexec as privileged programs";
    outcome = map entry_path root_work.privileged_programs;
    expectation = [
      "/usr/lib/polkit-1/polkit-agent-helper-1"
      "/usr/bin/pkexec"
    ];
  }
  {
    name = "polkit requests the account polkituser from the root";
    outcome = root_work.service_accounts;
    expectation = [ { name = "polkituser"; } ];
  }
  {
    name = "the service polkit-1 of the stack opens no login session";
    outcome = (value_for "authentication").services;
    expectation = [
      {
        name = "polkit-1";
        purpose = "confirmation";
        session = null;
        factor_combination = "alternative";
      }
    ];
  }
  {
    name = "a grant that names a factor the flavor states yields no error";
    outcome = guarded_errors { phrase = { }; };
    expectation = [ ];
  }
  {
    name = "a grant that names a factor the flavor lacks is an entry absence";
    outcome = map error_variant (guarded_errors {
      token = { };
    });
    expectation = [ "entry_absence" ];
  }
  {
    name = "the authorization states polkit as the mechanism a service asks";
    outcome = {
      inherit (yielded.interface.mechanism) name requirements;
    };
    expectation = {
      name = "polkit";
      requirements = [ "authentication" ];
    };
  }
  {
    name = "a grant a realization of action identities covers is a rule of polkit";
    outcome = map record_mechanisms identity_outcome.interface.grants;
    expectation = [ [ "polkit_rule" ] ];
  }
  {
    name = "the rules admit the account to the offered action identities";
    outcome =
      match ".*alice.*org.example.hypervisor.connect.*" identity_rules != null;
    expectation = true;
  }
]
