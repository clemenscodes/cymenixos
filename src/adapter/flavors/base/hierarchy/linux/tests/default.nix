{ core, platform }:
let
  inherit (builtins) map;
  inherit (core) process;
  adapter = platform.tree.nodes."flavors/base/hierarchy".adapters.linux;
  userland = {
    shell = {
      program = "/nix/store/a-shell/bin/sh";
      login_paths = [ "/bin/sh" ];
      refusal = "/nix/store/a-shell/bin/nologin";
    };
    packages = [ ];
    privileged_programs = [ ];
    commands = {
      memory_mount = process.invocation "/nix/store/a-mount/bin/mount" [ ];
      directory_creation = process.invocation "/nix/store/a-mkdir/bin/mk" [ ];
      marker = process.invocation "/nix/store/a-true/bin/true" [ ];
    };
  };
  kernel = {
    image = "/boot/kernel";
    parameters = [ "console=ttyS0" ];
  };
  initramfs.image = "/boot/initramfs";
  bootloader = {
    menu = { };
    files = [ ];
  };
  contribution_record = value: {
    path = [ "contributor" ];
    inherit value;
  };
  outcome =
    bootloader_choice: contributions:
    adapter.implementation {
      node = {
        programs = [ ];
        configuration_files = [ ];
      };
      settings = { };
      dependencies = {
        inherit kernel initramfs;
        init.program = "/init";
        inherit userland;
        bootloader = bootloader_choice;
      };
      inherit contributions;
      contribution_records = map contribution_record contributions;
    };
  contributed = [
    {
      accounts = [
        {
          name = "alice";
          home = "/home/alice";
          shell = "/bin/zsh";
          identifier = 1000;
        }
      ];
      groups = [ "audio" ];
      session_variables = [
        {
          name = "EDITOR";
          value = "vi";
        }
      ];
    }
    {
      groups = [ "audio" ];
      host_names = {
        sources = [ "mdns" ];
        tables = [ "/etc/hosts.d/machine" ];
      };
    }
  ];
  without_bootloader = outcome null [ ];
  with_bootloader = outcome bootloader [ ];
  entry_names = result: map (entry: entry.name) result.interface.entries;
in
[
  {
    name = "the hierarchy adapter receives no contribution";
    outcome = adapter.receivers;
    expectation = [ ];
  }
  {
    name = "a generation without a bootloader has seven entries";
    outcome = entry_names without_bootloader;
    expectation = [
      "activation"
      "switch"
      "kernel"
      "initramfs"
      "configuration.json"
      "accounts.json"
      "groups.json"
    ];
  }
  {
    name = "a generation with a bootloader has the boot record as well";
    outcome = entry_names with_bootloader;
    expectation = [
      "activation"
      "switch"
      "kernel"
      "initramfs"
      "configuration.json"
      "accounts.json"
      "groups.json"
      "boot.json"
    ];
  }
  {
    name = "the interface hands the image of the kernel on";
    outcome = without_bootloader.interface.kernel;
    expectation = "/boot/kernel";
  }
  {
    name = "the interface hands the image of the initramfs on";
    outcome = without_bootloader.interface.initramfs;
    expectation = "/boot/initramfs";
  }
  {
    name = "the interface hands the parameters of the kernel on";
    outcome = without_bootloader.interface.parameters;
    expectation = [ "console=ttyS0" ];
  }
  {
    name = "contributed accounts, groups and variables keep the entries";
    outcome = entry_names (outcome null contributed);
    expectation = entry_names without_bootloader;
  }
]
