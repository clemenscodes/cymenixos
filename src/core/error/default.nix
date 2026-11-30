{ module_system }:
let
  inherit (module_system.error)
    directory_text
    error_value
    name_listing
    path_text
    ;
  owner_text =
    owner:
    if owner.variant == "machine" then
      "the machine"
    else
      "the account ${owner.account_name}";
  descriptions = {
    authority_mismatch =
      error:
      "${directory_text error.directory}: the port ${error.key} "
      + "belongs to ${error.finding}, "
      + "and its place admits only a port of ${error.expectation}";
    authority_absence =
      error:
      "${directory_text error.directory}: the port ${error.key} "
      + "names no authority";
    action_absence =
      error:
      "${path_text error.path}: the resource kind ${error.kind_name} "
      + "has no action ${error.action_name}";
    acknowledgement_absence =
      error:
      "${path_text error.path}: the action ${error.action_name} "
      + "of the resource kind ${error.kind_name} "
      + "equals the authority of the machine, "
      + "and the grant states no acknowledgement of it";
    ownership_mismatch =
      error:
      "${path_text error.path}: the resource ${error.resource_name} "
      + "belongs to ${owner_text error.owner}, "
      + "so ${owner_text error.grantor} grants nothing of it";
    enforcement_absence =
      error:
      "${path_text error.path}: the mechanism ${error.mechanism_name} "
      + "cannot enforce the condition ${error.condition_variant} "
      + "in its position";
    factor_absence =
      error:
      "${path_text error.path}: the service ${error.service_name} "
      + "requires a factor beside the password, "
      + "and no factor of the stack applies to it";
    grant_absence =
      error:
      "${path_text error.path}: the role ${error.role_key} "
      + "of the account ${error.account_name} needs the action "
      + "${error.action_name} of the resource ${error.resource_name}, "
      + "and no grant of the account states it";
    mechanism_absence =
      error:
      "${path_text error.path}: no mechanism of the platform realizes "
      + "the action ${error.action_name} of the resource "
      + "${error.resource_name} of the kind ${error.kind_name}";
    variant_field_absence =
      error:
      "${path_text error.path}: the ${error.structure_name} "
      + "of the variant ${error.variant_name} requires this field";
    variant_field_excess =
      error:
      "${path_text error.path}: the ${error.structure_name} "
      + "of the variant ${error.variant_name} states nothing in this field";
    member_count_mismatch =
      error:
      "${path_text error.path}: the ${error.structure_name} "
      + "of the variant ${error.variant_name} combines "
      + "${error.expectation}, and it states ${toString error.count}";
    threshold_mismatch =
      error:
      "${path_text error.path}: the threshold requires between 1 and "
      + "${toString error.member_count} of its policies, "
      + "and it states ${toString error.count}";
    alternative_absence =
      error:
      "${path_text error.path}: the ${error.structure_name} states "
      + "exactly one of ${name_listing error.field_names}, and it states none";
    alternative_excess =
      error:
      "${path_text error.path}: the ${error.structure_name} states "
      + "exactly one of ${name_listing error.field_names}, "
      + "and it states more";
    mount_point_excess =
      error:
      "${path_text error.path}: the file system is the root that "
      + "${error.key} states, so its mount point is / and it states none";
    root_collision =
      error:
      "${path_text error.path}: the mount point / belongs to the root "
      + "that ${error.key} states, and this file system is not that root";
    volume_absence =
      error:
      "${path_text error.path}: the partition ${error.partition_name} "
      + "has a subpool, so the root names one of its volumes";
    volume_excess =
      error:
      "${path_text error.path}: the partition ${error.partition_name} "
      + "has no subpool, so the root names no volume, "
      + "and it names ${error.volume_name}";
    concern_absence =
      error:
      "${path_text error.path}: the role states an exception "
      + "of the concern ${error.key}, and the flavor states no node of it";
  };
  system_error = module_system.error;
  all_descriptions = system_error.descriptions // descriptions;
in
system_error
// {
  absence = system_error.absence // {
    authority = error_value "authority_absence" [
      "directory"
      "key"
    ];
    action = error_value "action_absence" [
      "path"
      "kind_name"
      "action_name"
    ];
    acknowledgement = error_value "acknowledgement_absence" [
      "path"
      "kind_name"
      "action_name"
    ];
    enforcement = error_value "enforcement_absence" [
      "path"
      "condition_variant"
      "mechanism_name"
    ];
    factor = error_value "factor_absence" [
      "path"
      "service_name"
    ];
    grant = error_value "grant_absence" [
      "path"
      "account_name"
      "role_key"
      "resource_name"
      "action_name"
    ];
    mechanism = error_value "mechanism_absence" [
      "path"
      "resource_name"
      "kind_name"
      "action_name"
    ];
    variant_field = error_value "variant_field_absence" [
      "path"
      "structure_name"
      "variant_name"
    ];
    alternative = error_value "alternative_absence" [
      "path"
      "structure_name"
      "field_names"
    ];
    volume = error_value "volume_absence" [
      "path"
      "partition_name"
    ];
    concern = error_value "concern_absence" [
      "path"
      "key"
    ];
  };
  excess = system_error.excess // {
    variant_field = error_value "variant_field_excess" [
      "path"
      "structure_name"
      "variant_name"
    ];
    alternative = error_value "alternative_excess" [
      "path"
      "structure_name"
      "field_names"
    ];
    mount_point = error_value "mount_point_excess" [
      "path"
      "key"
    ];
    volume = error_value "volume_excess" [
      "path"
      "partition_name"
      "volume_name"
    ];
  };
  mismatch = system_error.mismatch // {
    authority = error_value "authority_mismatch" [
      "directory"
      "key"
      "expectation"
      "finding"
    ];
    ownership = error_value "ownership_mismatch" [
      "path"
      "resource_name"
      "owner"
      "grantor"
    ];
    member_count = error_value "member_count_mismatch" [
      "path"
      "structure_name"
      "variant_name"
      "expectation"
      "count"
    ];
    threshold = error_value "threshold_mismatch" [
      "path"
      "member_count"
      "count"
    ];
  };
  collision = system_error.collision // {
    root = error_value "root_collision" [
      "path"
      "key"
    ];
  };
  descriptions = all_descriptions;
  description = error: all_descriptions.${error.variant} error;
}
