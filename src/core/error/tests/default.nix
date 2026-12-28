{ core }:
let
  inherit (core) error module_system;
in
[
  {
    name = "an authority mismatch names the port and both authorities";
    outcome = error.description (
      error.mismatch.authority {
        directory = [
          "preferences"
          "bootloader"
        ];
        key = "preferences.(user).bootloader";
        expectation = "an account";
        finding = "the machine";
      }
    );
    expectation =
      "src/preferences/bootloader: port preferences.(user).bootloader "
      + "belongs to the machine, the location admits only an account";
  }
  {
    name = "an account mismatch names the account whose entry alone it states";
    outcome = error.description (
      error.mismatch.account {
        path = [
          "preferences"
          "bob"
        ];
        account_name = "alice";
      }
    );
    expectation = "preferences.bob: account alice states only its own entry";
  }
  {
    name = "the domain describes an error of the module system too";
    outcome = error.description (
      module_system.error.absence.node {
        path = [ "profile" ];
        key = "environment.profile";
      }
    );
    expectation = "profile: port environment.profile required, no node of it";
  }
  {
    name = "an enforcement absence names the mechanism and the condition";
    outcome = error.description (
      error.absence.enforcement {
        path = [
          "accounts"
          "clemens"
          "grants"
          0
          "condition"
        ];
        condition_variant = "origin_seat";
        mechanism_name = "sudo";
      }
    );
    expectation =
      "accounts.clemens.grants[0].condition: mechanism sudo cannot enforce "
      + "condition origin_seat here";
  }
  {
    name = "a mechanism absence names the action and its resource";
    outcome = error.description (
      error.absence.mechanism {
        path = [
          "accounts"
          "alice"
          "grants"
          0
        ];
        resource_name = "container_engine";
        kind_name = "service_endpoint";
        action_name = "use";
      }
    );
    expectation =
      "accounts.alice.grants[0]: no mechanism for action use of resource "
      + "container_engine of kind service_endpoint";
  }
  {
    name = "a grant absence names the account, its role and the grant";
    outcome = error.description (
      error.absence.grant {
        path = [
          "accounts"
          "alice"
          "grants"
        ];
        account_name = "alice";
        role_key = "flavors.(flavor).session.desktop";
        resource_name = "graphics";
        action_name = "use";
      }
    );
    expectation =
      "accounts.alice.grants: role flavors.(flavor).session.desktop of "
      + "account alice needs action use of resource graphics, no grant";
  }
  {
    name = "a factor absence names the service that requires a factor";
    outcome = error.description (
      error.absence.factor {
        path = [
          "services"
          "sudo-conjunction"
        ];
        service_name = "sudo-conjunction";
      }
    );
    expectation =
      "services.sudo-conjunction: service sudo-conjunction requires a "
      + "factor beside the password, none applies";
  }
  {
    name = "a field a variant does not take names the structure and the variant";
    outcome = error.description (
      error.excess.variant_field {
        path = [
          "condition"
          "policy"
        ];
        structure_name = "condition";
        variant_name = "presence";
      }
    );
    expectation = "condition.policy: condition of variant presence admits nothing here";
  }
  {
    name = "a structure that states two of its alternatives names them";
    outcome = error.description (
      error.excess.alternative {
        path = [
          "realizations"
          0
        ];
        structure_name = "realization";
        field_names = [
          "group"
          "messages"
        ];
      }
    );
    expectation =
      "realizations[0]: realization needs exactly one of group and "
      + "messages, found several";
  }
  {
    name = "the domain offers the constructors of the module system";
    outcome =
      (error.absence.node {
        path = [ "profile" ];
        key = "environment.profile";
      }).variant;
    expectation = "node_absence";
  }
  {
    name = "a collision of the notification service names the center that serves them";
    outcome = error.description (
      error.collision.notification_service {
        path = [
          "preferences"
          "alice"
          "panel"
        ];
        key = "flavors.(flavor).session.desktop.notifications";
      }
    );
    expectation =
      "preferences.alice.panel: center of "
      + "flavors.(flavor).session.desktop.notifications already serves the "
      + "notifications";
  }
]
