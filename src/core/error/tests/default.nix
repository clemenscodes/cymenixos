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
      "src/preferences/bootloader: the port preferences.(user).bootloader "
      + "belongs to the machine, and its place admits only a port of "
      + "an account";
  }
  {
    name = "the domain describes an error of the module system too";
    outcome = error.description (
      module_system.error.absence.node {
        path = [ "profile" ];
        key = "environment.profile";
      }
    );
    expectation =
      "profile: the port environment.profile is required, "
      + "and the configuration states no node of it";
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
      "accounts.clemens.grants[0].condition: the mechanism sudo "
      + "cannot enforce the condition origin_seat in its position";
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
      "accounts.alice.grants[0]: no mechanism of the platform realizes "
      + "the action use of the resource container_engine "
      + "of the kind service_endpoint";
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
      "accounts.alice.grants: the role flavors.(flavor).session.desktop "
      + "of the account alice needs the action use of the resource "
      + "graphics, and no grant of the account states it";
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
      "services.sudo-conjunction: the service sudo-conjunction requires a factor "
      + "beside the password, and no factor of the stack applies to it";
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
    expectation =
      "condition.policy: the condition of the variant presence "
      + "states nothing in this field";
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
      "realizations[0]: the realization states exactly one of group and "
      + "messages, and it states more";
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
]
