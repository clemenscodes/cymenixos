{ module_system }:
let
  inherit (module_system) error;
in
[
  {
    name = "an absent selection names the port and the adapter it does not select";
    outcome = error.description (
      error.absence.selection {
        path = [
          "browsers"
          "default_browser"
        ];
        key = "browsers";
        adapter_name = "firefox";
      }
    );
    expectation = "browsers.default_browser: port browsers selects no adapter firefox";
  }
  {
    name = "a type mismatch describes its path with the index of a list";
    outcome = error.description (
      error.mismatch.type {
        path = [
          "text_editors"
          2
          "theme"
        ];
        expectation = "a text";
        finding = "an integer";
      }
    );
    expectation = "text_editors[2].theme: expected a text, found an integer";
  }
  {
    name = "an error at the root describes the configuration";
    outcome = error.description (
      error.mismatch.type {
        path = [ ];
        expectation = "a structure machine";
        finding = "a list";
      }
    );
    expectation =
      "the configuration: expected a structure machine, " + "found a list";
  }
  {
    name = "a collision of contributions names both contributors";
    outcome = error.description (
      error.collision.contribution {
        path = [
          "stack"
          "services"
          "hyprlock"
        ];
        contributors = [
          [
            "lock"
            "alice"
          ]
          [
            "lock"
            "bob"
          ]
        ];
      }
    );
    expectation = "stack.services.hyprlock: different values from lock.alice and lock.bob";
  }
  {
    name = "a collision of contributions keeps its contributors below a prefix";
    outcome =
      (error.prefixed_error [ "flavors" ] (
        error.collision.contribution {
          path = [ "services" ];
          contributors = [ [ "lock" ] ];
        }
      )).contributors;
    expectation = [ [ "lock" ] ];
  }
  {
    name = "a cycle describes its paths in their order";
    outcome = error.description (
      error.cycle {
        paths = [
          [ "alpha" ]
          [ "beta" ]
        ];
      }
    );
    expectation = "alpha -> beta: cycle of dependencies";
  }
  {
    name = "a key exclusion names the keys its start admits";
    outcome = error.description (
      error.key_exclusion {
        path = [ "environment" ];
        keys = [
          "system"
          "flavors"
        ];
      }
    );
    expectation = "environment: start of the configuration admits only system and flavors";
  }
  {
    name = "an admission absence names the entry its admission lacks";
    outcome = error.description (
      error.absence.admission {
        path = [
          "preferences"
          "bob"
        ];
        key = "preferences.(user)";
        entry_name = "bob";
        admission_key = "system.users.accounts";
      }
    );
    expectation =
      "preferences.bob: port preferences.(user) admits only entries of "
      + "system.users.accounts, not bob";
  }
  {
    name = "a marker absence names the key without the marker of the entry";
    outcome = error.description (
      error.absence.marker {
        path = [
          "preferences"
          "alice"
          "startup"
        ];
        key = "flavors.(flavor).startup";
        entry_key = "preferences.(user)";
        marker_name = "authority.account";
      }
    );
    expectation =
      "preferences.alice.startup: no port with marker authority.account in "
      + "flavors.(flavor).startup, required by an entry of preferences.(user)";
  }
  {
    name = "a delivery absence names the port that loses no contribution";
    outcome = error.description (
      error.absence.delivery {
        path = [
          "system"
          "source"
          "contributions"
          0
        ];
        key = "flavors.(flavor).sink";
      }
    );
    expectation =
      "system.source.contributions[0]: contribution lost, no reachable node "
      + "of port flavors.(flavor).sink";
  }
  {
    name = "a prefixed error places its path and its paths below the prefix";
    outcome = map (error.prefixed_error [ "environment" ]) [
      (error.absence.key {
        path = [ "shell" ];
        key = "";
      })
      (error.cycle {
        paths = [
          [ "alpha" ]
          [ "beta" ]
        ];
      })
      (error.mismatch.declaration { directory = [ "stray" ]; })
    ];
    expectation = [
      {
        variant = "key_absence";
        path = [
          "environment"
          "shell"
        ];
        key = "";
      }
      {
        variant = "cycle";
        paths = [
          [
            "environment"
            "alpha"
          ]
          [
            "environment"
            "beta"
          ]
        ];
      }
      {
        variant = "declaration_mismatch";
        directory = [ "stray" ];
      }
    ];
  }
]
