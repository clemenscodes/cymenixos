{ module_system }:
let
  inherit (module_system) error;
in
[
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
    expectation =
      "stack.services.hyprlock: the contributors lock.alice and lock.bob "
      + "state it with different values";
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
    expectation = "the nodes at alpha -> beta depend on each other in a cycle";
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
    expectation =
      "environment: the start of the configuration admits "
      + "the keys system and flavors alone";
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
      "preferences.bob: the port preferences.(user) admits only the "
      + "entries that system.users.accounts names, and it names no bob";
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
      "preferences.alice.startup: an entry of preferences.(user) states "
      + "only ports with the marker authority.account, "
      + "and flavors.(flavor).startup contains none";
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
      "system.source.contributions[0]: the port flavors.(flavor).sink "
      + "loses no contribution, and the configuration states no node "
      + "of it that this one reaches";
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
