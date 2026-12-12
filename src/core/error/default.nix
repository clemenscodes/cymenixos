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
      "account ${owner.account_name}";
  descriptions = {
    authority_mismatch =
      error:
      "${directory_text error.directory}: port ${error.key} "
      + "belongs to ${error.finding}, "
      + "place admits only ${error.expectation}";
    account_mismatch =
      error:
      "${path_text error.path}: account ${error.account_name} "
      + "states only its own entry";
    authority_absence =
      error:
      "${directory_text error.directory}: port ${error.key} names no authority";
    action_absence =
      error:
      "${path_text error.path}: resource kind ${error.kind_name} "
      + "has no action ${error.action_name}";
    acknowledgement_absence =
      error:
      "${path_text error.path}: action ${error.action_name} "
      + "of resource kind ${error.kind_name} "
      + "equals the authority of the machine, no acknowledgement";
    ownership_mismatch =
      error:
      "${path_text error.path}: resource ${error.resource_name} "
      + "belongs to ${owner_text error.owner}, "
      + "not ${owner_text error.grantor}";
    enforcement_absence =
      error:
      "${path_text error.path}: mechanism ${error.mechanism_name} "
      + "cannot enforce condition ${error.condition_variant} here";
    factor_absence =
      error:
      "${path_text error.path}: service ${error.service_name} "
      + "requires a factor beside the password, none applies";
    grant_absence =
      error:
      "${path_text error.path}: role ${error.role_key} "
      + "of account ${error.account_name} needs action "
      + "${error.action_name} of resource ${error.resource_name}, "
      + "no grant";
    mechanism_absence =
      error:
      "${path_text error.path}: no mechanism for action ${error.action_name} "
      + "of resource ${error.resource_name} of kind ${error.kind_name}";
    variant_field_absence =
      error:
      "${path_text error.path}: ${error.structure_name} "
      + "of variant ${error.variant_name} requires this field";
    variant_field_excess =
      error:
      "${path_text error.path}: ${error.structure_name} "
      + "of variant ${error.variant_name} admits nothing here";
    member_count_mismatch =
      error:
      "${path_text error.path}: ${error.structure_name} "
      + "of variant ${error.variant_name} combines "
      + "${error.expectation}, found ${toString error.count}";
    threshold_mismatch =
      error:
      "${path_text error.path}: threshold outside 1 to "
      + "${toString error.member_count}, found ${toString error.count}";
    alternative_absence =
      error:
      "${path_text error.path}: ${error.structure_name} needs "
      + "exactly one of ${name_listing error.field_names}, found none";
    alternative_excess =
      error:
      "${path_text error.path}: ${error.structure_name} needs "
      + "exactly one of ${name_listing error.field_names}, found several";
    mapper_name_mismatch =
      error:
      "${path_text error.path}: name ${error.entry_name} contains a dash, "
      + "the separator of the names of the device mapper";
    mount_point_excess =
      error: "${path_text error.path}: root of ${error.key} takes no mount point";
    notification_service_collision =
      error:
      "${path_text error.path}: panel of ${error.key} "
      + "already serves the notifications";
    root_collision =
      error:
      "${path_text error.path}: mount point / belongs to the root "
      + "of ${error.key}";
    volume_absence =
      error:
      "${path_text error.path}: partition ${error.partition_name} "
      + "has a subpool, root names no volume";
    volume_excess =
      error:
      "${path_text error.path}: partition ${error.partition_name} "
      + "has no subpool, root names volume ${error.volume_name}";
    volume_collision =
      error:
      "${path_text error.path}: partition ${error.partition_name} "
      + "has several volumes ${error.volume_name}, at ${name_listing error.places}";
    file_system_absence =
      error:
      "${path_text error.path}: root partition ${error.partition_name} "
      + "has no file system";
    disk_absence =
      error: "${path_text error.path}: root pool ${error.pool_name} has no disk";
    boot_partition_absence =
      error:
      "${path_text error.path}: the bootloader names the partition "
      + "${error.partition_name} of the pool ${error.pool_name}, which is not declared";
    installation_absence =
      error:
      "${path_text error.path}: bootloader has no installation "
      + "for medium ${error.medium_name}";
    identifier_absence =
      error:
      "${path_text error.path}: root pool ${error.pool_name} "
      + "has no identifier for the initramfs";
    service_absence =
      error:
      "${path_text error.path}: depends on services of port ${error.key}, "
      + "none stated";
    concern_absence =
      error:
      "${path_text error.path}: exception of concern ${error.key}, "
      + "flavor states no node of it";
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
    service = error_value "service_absence" [
      "path"
      "key"
    ];
    file_system = error_value "file_system_absence" [
      "path"
      "partition_name"
    ];
    disk = error_value "disk_absence" [
      "path"
      "pool_name"
    ];
    boot_partition = error_value "boot_partition_absence" [
      "path"
      "pool_name"
      "partition_name"
    ];
    installation = error_value "installation_absence" [
      "path"
      "medium_name"
    ];
    identifier = error_value "identifier_absence" [
      "path"
      "pool_name"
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
    account = error_value "account_mismatch" [
      "path"
      "account_name"
    ];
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
    mapper_name = error_value "mapper_name_mismatch" [
      "path"
      "entry_name"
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
    notification_service = error_value "notification_service_collision" [
      "path"
      "key"
    ];
    volume = error_value "volume_collision" [
      "path"
      "partition_name"
      "volume_name"
      "places"
    ];
  };
  descriptions = all_descriptions;
  description = error: all_descriptions.${error.variant} error;
}
