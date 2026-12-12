{ cymenixos, ... }:
let
  inherit (cymenixos) authentication permission;
  inherit (cymenixos.module_system) configuration tree;
  ports = { };
  authorization_port = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
    };
  };
  ports_tree = tree {
    declaration = null;
    children.flavors = {
      declaration = import ../../.. {
        cymenixos = cymenixos // {
          inherit ports;
        };
      };
      children.security = {
        declaration = null;
        children.authorization = {
          declaration = authorization_port;
          children = { };
        };
      };
    };
  };
  errors =
    authorization:
    (configuration {
      tree = ports_tree;
      value.flavors = {
        default_flavor = "desktop";
        desktop.security.authorization = authorization;
      };
    }).errors;
  audio = permission.resource {
    name = "audio";
    kind = permission.resource.kind {
      name = "audio";
      actions = [ "use" ];
    };
  };
  container_engine = permission.resource {
    name = "container_engine";
    kind = permission.resource.kind {
      name = "service_endpoint";
      actions = [
        "use"
        "administer"
      ];
      escalations = [ "administer" ];
    };
  };
  present_audio = permission.grant audio [ "use" ] {
    condition = permission.condition.presence;
  };
  desktop = permission.role "desktop" [ present_audio ];
  administration = permission.grant container_engine [ "administer" ];
  acknowledgement = permission.acknowledgement.machine_authority;
  confirmation = permission.condition.authentication (
    authentication.disjunction [
      (authentication.factor "phrase")
      (authentication.factor "token")
    ]
  );
  grant_path = [
    "flavors"
    "desktop"
    "security"
    "authorization"
    "accounts"
    "alice"
    "grants"
    0
  ];
in
[
  {
    name = "an authorization accepts the roles and grants of its accounts";
    outcome = errors {
      accounts = {
        alice.roles = [ desktop ];
        clemens.grants = [
          (administration {
            inherit acknowledgement;
            condition = confirmation;
          })
        ];
      };
    };
    expectation = [ ];
  }
  {
    name = "an authorization refuses an action its kind lacks at its path";
    outcome = errors {
      accounts.alice.grants = [ (permission.grant audio [ "record" ] { }) ];
    };
    expectation = [
      {
        variant = "action_absence";
        path = grant_path ++ [
          "actions"
          0
        ];
        kind_name = "audio";
        action_name = "record";
      }
    ];
  }
  {
    name = "an authorization refuses an unacknowledged escalation";
    outcome = errors { accounts.alice.grants = [ (administration { }) ]; };
    expectation = [
      {
        variant = "acknowledgement_absence";
        path = grant_path ++ [
          "actions"
          0
        ];
        kind_name = "service_endpoint";
        action_name = "administer";
      }
    ];
  }
  {
    name = "an authorization refuses a grant that is no grant";
    outcome = map (error: error.variant) (errors {
      accounts.alice.grants = [ "audio" ];
    });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an authorization acknowledges the escalations of a service identity";
    outcome = errors {
      service_identities.sunshine = { inherit acknowledgement; };
    };
    expectation = [ ];
  }
  {
    name = "an acknowledgement is that of the machine authority alone";
    outcome = map (error: error.variant) (errors {
      service_identities.sunshine.acknowledgement = "root";
    });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an authorization depends on the factors and the login alone";
    outcome = builtins.attrNames authorization_port.dependencies;
    expectation = [
      "factors"
      "login"
    ];
  }
  {
    name = "an authorization records its grants and its mechanism in its interface";
    outcome = builtins.attrNames authorization_port.interface.fields;
    expectation = [
      "grants"
      "mechanism"
    ];
  }
  {
    name = "the mechanism of an authorization is a mechanism of the permission";
    outcome = authorization_port.interface.fields.mechanism.type.name;
    expectation = "mechanism";
  }
  {
    name = "an authorization receives providers, needs and realizations";
    outcome = builtins.attrNames authorization_port.reception.structure.fields;
    expectation = [
      "needs"
      "providers"
      "realizations"
    ];
  }
  {
    name = "an authorization loses no contribution";
    outcome = authorization_port.reception.presence.name;
    expectation = "requirement";
  }
  {
    name = "an authorization belongs to the machine";
    outcome = map (marker: marker.name) authorization_port.markers;
    expectation = [ "authority.machine" ];
  }
]
