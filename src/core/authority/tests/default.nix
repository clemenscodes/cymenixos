{ core }:
let
  inherit (core) authority;
  variant = error: error.variant;
  variants = errors: map variant errors;
in
[
  {
    name = "the markers of the machine and of an account differ";
    outcome = [
      authority.machine_marker.name
      authority.account_marker.name
    ];
    expectation = [
      "authority.machine"
      "authority.account"
    ];
  }
  {
    name = "the authority of an account names its account";
    outcome = authority.account "alice";
    expectation = {
      variant = "authority";
      name = "account";
      account_name = "alice";
    };
  }
  {
    name = "the machine states system and flavors, and the users preferences";
    outcome = {
      inherit (authority) machine_roots account_roots;
    };
    expectation = {
      machine_roots = [
        "system"
        "flavors"
      ];
      account_roots = [ "preferences" ];
    };
  }
  {
    name = "a configuration of an account that states its own entry has no error";
    outcome = authority.configuration_errors {
      authority = authority.account "alice";
      preferences.alice.applications.terminal.adapter = "kitty";
    };
    expectation = [ ];
  }
  {
    name = "a configuration of the machine is no configuration of an account";
    outcome = authority.configuration_errors {
      authority = authority.machine;
      preferences.alice = { };
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "authority" ];
        expectation = "the authority of an account";
        finding = "the authority machine";
      }
    ];
  }
  {
    name = "a configuration of an account without an authority is an error";
    outcome = variants (
      authority.configuration_errors { preferences.alice = { }; }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an authority of an account without the name of its account is an error";
    outcome = authority.configuration_errors {
      authority = {
        variant = "authority";
        name = "account";
      };
      preferences.alice = { };
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "authority"
          "account_name"
        ];
        expectation = "the name of an account";
        finding = "nothing";
      }
    ];
  }
  {
    name = "an authority whose name is no text is an error";
    outcome = authority.configuration_errors {
      authority = {
        variant = "authority";
        name = 3;
      };
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "authority" ];
        expectation = "the authority of an account";
        finding = "the authority without a name";
      }
    ];
  }
  {
    name = "preferences that are no set of entries are an error";
    outcome = authority.configuration_errors {
      authority = authority.account "alice";
      preferences = [ "alice" ];
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "preferences" ];
        expectation = "the preferences by the names of accounts";
        finding = "a list";
      }
    ];
  }
  {
    name = "a configuration that is no set of keys is an error";
    outcome = variants (authority.configuration_errors "alice");
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a configuration of an account reaches no port of the machine";
    outcome = authority.configuration_errors {
      authority = authority.account "alice";
      flavors.console.startup.kernel.adapter = "linux";
      system.startup.bootloader.adapter = "grub_bios";
    };
    expectation = [
      {
        variant = "key_exclusion";
        path = [ "flavors" ];
        keys = [
          "authority"
          "preferences"
        ];
      }
      {
        variant = "key_exclusion";
        path = [ "system" ];
        keys = [
          "authority"
          "preferences"
        ];
      }
    ];
  }
  {
    name = "a configuration of an account states no entry of another account";
    outcome = authority.configuration_errors {
      authority = authority.account "alice";
      preferences = {
        alice = { };
        bob = { };
      };
    };
    expectation = [
      {
        variant = "account_mismatch";
        path = [
          "preferences"
          "bob"
        ];
        account_name = "alice";
      }
    ];
  }
]
