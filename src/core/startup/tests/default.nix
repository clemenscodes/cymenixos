{ core }:
let
  inherit (builtins) attrNames;
  inherit (core.startup) structures;
  inherit (structures) work early_kernel;
  inherit (core.module_system) filling;
  early_fields = work.early.fields;
  file_system_fields = work.boot.fields.file_systems.type.element.fields;
in
[
  {
    name =
      "the early work of an initramfs states its modules, its phases, "
      + "its contents, its files, its prepended archives, its firmware, "
      + "its mount points and the paths the start requires";
    outcome = attrNames early_fields;
    expectation = [
      "contents"
      "files"
      "firmware"
      "modules"
      "mount_points"
      "phases"
      "prepended_archives"
      "required_paths"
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
      "an initramfs receives the phases of the console, of the devices, of the block "
      + "devices, of the resumption, of the root, of the mounts, of the persistence and of "
      + "its completion";
    outcome = attrNames early_fields.phases.type.fields;
    expectation = [
      "block_device"
      "completion"
      "console"
      "devices"
      "mounts"
      "persistence"
      "resumption"
      "root"
    ];
  }
  {
    name = "early work that states no phases fills every list of invocations";
    outcome =
      (filling {
        type = work.early;
        value = { };
      }).phases;
    expectation = {
      block_device = [ ];
      console = [ ];
      resumption = [ ];
      root = [ ];
      mounts = [ ];
      persistence = [ ];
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
      + " and lines of the configuration of the loader of the modules";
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
      + "readers, the stage at which it mounts, the drivers through which the firmware reads it"
      + " and"
      + " the entries of its location, its pool and its partition, the name a bootloader gives"
      + " its device, the identity by which a bootloader finds it, the early layers below it"
      + " and its early mount";
    outcome = attrNames work.boot.fields.file_systems.type.element.fields;
    expectation = [
      "boot_device"
      "early_mount"
      "entries"
      "firmware_drivers"
      "identity"
      "layers"
      "mount_point"
      "mount_stage"
      "root"
    ];
  }
  {
    name =
      "an early layer states its opening, its closing, its programs and the kernel it needs,"
      + " and a measured program its sealing and its verification";
    outcome = {
      layer = attrNames file_system_fields.layers.type.element.fields;
      kernel = attrNames early_kernel.fields;
      measured_fields = attrNames work.boot.fields.measured_programs.type.element.fields;
    };
    expectation = {
      layer = [
        "closing"
        "kernel"
        "opening"
        "programs"
      ];
      kernel = [
        "inputs"
        "integrations"
        "options"
      ];
      measured_fields = [
        "sealing"
        "verification"
      ];
    };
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
