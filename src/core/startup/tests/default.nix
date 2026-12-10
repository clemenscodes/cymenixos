{ core }:
let
  inherit (builtins) attrNames;
  inherit (core.startup) structures;
  inherit (structures) work;
  inherit (core.module_system) filling;
  early_fields = work.early.fields;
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
    name = "a kernel receives its parameters, refused modules, module sets and tunables";
    outcome = attrNames work.kernel.fields;
    expectation = [
      "blacklisted_modules"
      "module_sets"
      "parameters"
      "tunables"
    ];
  }
  {
    name = "the work of a bootloader states the early files, its growths, programs and entries";
    outcome = attrNames work.boot.fields;
    expectation = [
      "early_files"
      "firmware_entries"
      "growths"
      "measured_programs"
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
