{ cymenixos }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.ports.flavors.applications.mail) accounts;
  inherit (cymenixos.tree.ports.flavors.applications.mail) synchronization;
  variants = errors: map (stated_error: stated_error.variant) errors;
  filled_settings = filling {
    type = synchronization.settings;
    value = { };
  };
  interface_errors =
    value:
    variants (
      type.errors {
        type = synchronization.interface;
        inherit value;
      }
    );
  default_errors =
    value:
    variants (
      type.errors {
        type = synchronization.settings;
        inherit value;
      }
    );
  interface.mailbox_directory = ".local/share/mail";
in
[
  {
    name = "the synchronization of mail is a role of a user";
    outcome = map (marker: marker.name) synchronization.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a flavor may leave out the synchronization of mail";
    outcome = synchronization.adapters.name;
    expectation = "list";
  }
  {
    name = "an adapter of the synchronization of mail costs an activation";
    outcome = synchronization.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "every synchronizer of mail is one of a list of adapters";
    outcome = synchronization.adapters.name;
    expectation = "list";
  }
  {
    name = "the synchronizers of mail name no default synchronizer by default";
    outcome = filled_settings.default_synchronizer;
    expectation = null;
  }
  {
    name = "the default synchronizer of mail names an adapter the node selects";
    outcome = default_errors { default_synchronizer = "isync"; };
    expectation = [ ];
  }
  {
    name = "the synchronization of mail reads the collection of the accounts";
    outcome = synchronization.dependencies.accounts == type.collection accounts;
    expectation = true;
  }
  {
    name = "the synchronization leaves the directory of the mailboxes to its adapter by default";
    outcome = filled_settings.mailbox_directory;
    expectation = null;
  }
  {
    name = "the synchronization of mail runs every ten minutes by default";
    outcome = filled_settings.interval;
    expectation.milliseconds = 600000;
  }
  {
    name = "the synchronization of mail retains every message by default";
    outcome = filled_settings.retention.messages;
    expectation = null;
  }
  {
    name = "the synchronization of mail pushes no folder and notifies nothing by default";
    outcome = filled_settings.push;
    expectation = {
      folders = [ ];
      notification = {
        summary = null;
        body = null;
      };
    };
  }
  {
    name = "a retention of mail counts messages, never a text";
    outcome = default_errors { retention.messages = "all"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the interface offers the mailboxes";
    outcome = interface_errors interface;
    expectation = [ ];
  }
  {
    name = "the interface announces the arrival of mail to a panel with a summary and a body";
    outcome = interface_errors (
      interface
      // {
        announcement = {
          summary = "New mail";
          body = null;
        };
      }
    );
    expectation = [ ];
  }
  {
    name = "an announcement without its summary misses a field";
    outcome = interface_errors (interface // { announcement.body = "Mail"; });
    expectation = [ "field_absence" ];
  }
  {
    name = "an interface without the mailboxes misses a field";
    outcome = interface_errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "the interface of the synchronization offers no program of submission";
    outcome = interface_errors (
      interface // { submission_program = "/usr/bin/msmtp"; }
    );
    expectation = [ "field_excess" ];
  }
]
