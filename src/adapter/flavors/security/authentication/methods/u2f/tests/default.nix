{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    head
    match
    parseDrvName
    removeAttrs
    ;
  inherit (cymenixos) filling type;
  u2f =
    cymenixos.tree.nodes."flavors/security/authentication/methods".adapters.u2f;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = u2f.settings;
        inherit value;
      }
    );
  stated.registrations = [
    {
      account = "alice";
      mappings = [
        "first"
        "second"
      ];
    }
  ];
  filled_settings =
    value:
    filling {
      type = u2f.settings;
      inherit value;
    };
  realization =
    value:
    (u2f.implementation {
      node.purposes = [ "console_login" ];
      settings = filled_settings value;
    }).interface.realization;
  yielded_work = realization stated;
  stack = head yielded_work.authentication;
  root_work = head yielded_work.root;
  store_name = text: head (match "/nix/store/[a-z0-9]{32}-(.*)" text);
  package_name = package: (parseDrvName (store_name "${package}")).name;
  factor = head stack.factors;
  key_file = head root_work.configuration_files;
  module_arguments =
    value:
    (head (head (realization value).authentication).factors).modules.pam.arguments;
in
[
  {
    name = "a u2f method without its registrations misses a field";
    outcome = errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "a registration with its account and its mappings conforms";
    outcome = errors stated;
    expectation = [ ];
  }
  {
    name = "a registration without its account misses a field";
    outcome = errors { registrations = [ { mappings = [ "first" ]; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a registration whose mappings are one text is no list";
    outcome = errors {
      registrations = [
        {
          account = "alice";
          mappings = "first";
        }
      ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the cue of a u2f method is a boolean, never a text";
    outcome = errors (stated // { cue = "sound"; });
    expectation = [ "type_mismatch" ];
  }
  {
    name =
      "u2f offers its realization in the channels authentication and root, and leaves the"
      + " access to the keys to the hardware tokens";
    outcome = attrNames yielded_work;
    expectation = [
      "authentication"
      "root"
    ];
  }
  {
    name = "the factor of u2f takes the purposes of its node";
    outcome = factor.purposes;
    expectation = [ "console_login" ];
  }
  {
    name = "the factor of u2f offers pam_u2f of its package as its module of pam";
    outcome = baseNameOf factor.modules.pam.path;
    expectation = "pam_u2f.so";
  }
  {
    name = "the module of u2f reads the file of the keys and requests no cue by default";
    outcome = factor.modules.pam.arguments;
    expectation = [ "authfile=/etc/u2f_keys" ];
  }
  {
    name = "a declared cue, verification and origin reach the arguments of the module";
    outcome = module_arguments (
      stated
      // {
        cue = true;
        verification = {
          pin = true;
          user = false;
        };
        origin = "pam://machine";
        unregistered_account.passage = true;
      }
    );
    expectation = [
      "authfile=/etc/u2f_keys"
      "cue"
      "pinverification=1"
      "userverification=0"
      "origin=pam://machine"
      "nouserok"
    ];
  }
  {
    name = "u2f places the file of the keys and requests no group";
    outcome = {
      groups = root_work.groups or [ ];
      inherit (key_file) path;
      name = store_name key_file.source;
    };
    expectation = {
      groups = [ ];
      path = "/etc/u2f_keys";
      name = "u2f_keys";
    };
  }
  {
    name = "u2f offers the root the package pam_u2f";
    outcome = map package_name root_work.programs;
    expectation = [ "pam_u2f" ];
  }
  {
    name = "a u2f method shows no cue and leaves the verification and the origin to the key";
    outcome = removeAttrs (filled_settings stated) [ "registrations" ];
    expectation = {
      cue = false;
      verification = {
        pin = null;
        user = null;
      };
      origin = null;
      unregistered_account.passage = false;
    };
  }
]
