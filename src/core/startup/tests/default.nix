{ core }:
let
  inherit (builtins) attrNames;
  inherit (core.startup) structures;
  inherit (structures) work;
  inherit (core.module_system) filling;
  early_fields = work.early.fields;
  file_system_fields = work.boot.fields.file_systems.type.element.fields;
in
[
  {
    name =
      "the early work of an initramfs states its modules, its steps, "
      + "its contents, its files, its prepended archives and its firmware";
    outcome = attrNames early_fields;
    expectation = [
      "contents"
      "files"
      "firmware"
      "modules"
      "prepended_archives"
      "steps"
    ];
  }
  {
    name =
      "an initramfs receives the modules it loads at its start "
      + "and those it loads on demand";
    outcome = attrNames early_fields.modules.type.fields;
    expectation = [
      "demand"
      "start"
    ];
  }
  {
    name =
      "an initramfs receives the steps of the console, of the devices, of the block "
      + "devices, of the resumption, of the root and of its completion";
    outcome = attrNames early_fields.steps.type.fields;
    expectation = [
      "block_device"
      "completion"
      "console"
      "devices"
      "resumption"
      "root"
    ];
  }
  {
    name = "early work that states no steps fills every list of steps";
    outcome =
      (filling {
        type = work.early;
        value = { };
      }).steps;
    expectation = {
      block_device = [ ];
      console = [ ];
      resumption = [ ];
      root = [ ];
      devices = [ ];
      completion = [ ];
    };
  }
  {
    name = "a kernel receives its parameters, its modules and its tunables";
    outcome = attrNames work.kernel.fields;
    expectation = [
      "modules"
      "parameters"
      "tunables"
    ];
  }
  {
    name =
      "the modules of a kernel are its sets, the modules to start, the refused modules"
      + " and lines of the configuration of modprobe";
    outcome = attrNames work.kernel.fields.modules.type.fields;
    expectation = [
      "configuration"
      "refusals"
      "sets"
      "start"
    ];
  }
  {
    name = "a module set states its path in the package set of the kernel and its patches";
    outcome =
      (filling {
        type = work.kernel;
        value.modules.sets = [ { path = [ "openrazer" ]; } ];
      }).modules.sets;
    expectation = [
      {
        path = [ "openrazer" ];
        patches = [ ];
      }
    ];
  }
  {
    name =
      "the work of a bootloader states the early files, its growths, programs, "
      + "entries and the file systems that may contain its files";
    outcome = attrNames work.boot.fields;
    expectation = [
      "early_files"
      "file_systems"
      "firmware_entries"
      "growths"
      "measured_programs"
    ];
  }
  {
    name =
      "a file system of the boot files states its mount point, its root in the syntax of the "
      + "readers, the plan that mounts it, the drivers through which the firmware reads it and"
      + " the entries of its place, its pool and its partition, the name a bootloader gives"
      + " its device and the identity by which a bootloader finds it";
    outcome = attrNames work.boot.fields.file_systems.type.element.fields;
    expectation = [
      "boot_device"
      "entries"
      "firmware_drivers"
      "identity"
      "mount_plan"
      "mount_point"
      "root"
    ];
  }
  {
    name = "the identity of a file system is a UUID or a label, with its value";
    outcome = {
      fields = attrNames file_system_fields.identity.type.element.fields;
    };
    expectation.fields = [
      "kind"
      "value"
    ];
  }
  {
    name = "an early file states its path in the initramfs and its source";
    outcome = attrNames structures.early_file.fields;
    expectation = [
      "path"
      "source"
    ];
  }
]
