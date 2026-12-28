{ core }:
let
  inherit (core.module_system) filling type;
  inherit (core.secrets) reading;
  inherit (core.secrets.structures) offer secret;
  publication = {
    directory = "/run/secrets";
    account_directory = "/run/secrets/home";
    claim = source: "${source}" == "${./secret.age}";
  };
  secret_reading =
    publications: source: owner:
    reading {
      inherit publications source owner;
      path = [ "token" ];
      name = "gh/token";
    };
  error_variants = stated: map (stated_error: stated_error.variant) stated.errors;
in
[
  {
    name =
      "an offered secret belongs to the machine, is read by its owner alone and is no "
      + "provision by default";
    outcome = filling {
      type = offer;
      value = {
        name = "wifi";
        source = "/store/wifi";
      };
    };
    expectation = {
      name = "wifi";
      source = "/store/wifi";
      owner = null;
      provision_path = null;
    };
  }
  {
    name = "a secret is a path or a text, and a path lands in the store";
    outcome = {
      path = builtins.substring 0 11 (filling {
        type = secret;
        value = ./default.nix;
      });
      integer = map (stated_error: stated_error.variant) (
        type.errors {
          type = secret;
          value = 1;
        }
      );
    };
    expectation = {
      path = "/nix/store/";
      integer = [ "type_mismatch" ];
    };
  }
  {
    name = "a secret one adapter claims is written where that adapter writes it";
    outcome =
      let
        machine_reading = secret_reading { age = publication; } ./secret.age null;
        account_reading = secret_reading { age = publication; } ./secret.age "alice";
      in
      {
        machine = machine_reading.path;
        account = account_reading.path;
        errors = machine_reading.errors ++ account_reading.errors;
        owner = account_reading.offer.owner;
      };
    expectation = {
      machine = "/run/secrets/gh/token";
      account = "/run/secrets/home/alice/gh/token";
      errors = [ ];
      owner = "alice";
    };
  }
  {
    name = "a secret of a format no selected adapter claims is an error at its setting";
    outcome =
      let
        stated = secret_reading { age = publication; } ./README.md null;
      in
      {
        variants = error_variants stated;
        inherit (builtins.head stated.errors) path;
      };
    expectation = {
      variants = [ "type_mismatch" ];
      path = [ "token" ];
    };
  }
  {
    name = "a secret that two adapters claim is an error";
    outcome = error_variants (
      secret_reading {
        age = publication;
        sops = publication;
      } ./secret.age null
    );
    expectation = [ "type_mismatch" ];
  }
]
