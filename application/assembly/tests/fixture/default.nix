{module_system}: let
  inherit (module_system) adapter contribution cost port structure type;
  kernel_port = port {
    name = "startup.kernel";
    adapter_cost = cost.reboot;
    interface = structure.closed "kernel interface" {image = structure.field type.text {};};
  };
  service = structure.closed "service" {program = structure.field type.text {};};
  service_manager_port = port {
    name = "services.service_manager";
    adapter_cost = cost.reboot;
    reception = service;
    interface = structure.closed "service manager interface" {programs = structure.field (type.list type.text) {};};
  };
  bootloader_port = port {
    name = "startup.bootloader";
    adapter_cost = cost.migration;
    settings = structure.closed "bootloader settings" {menu_timeout = structure.field type.integer {default = 5;};};
    dependencies = {kernel = type.adapter kernel_port;};
    interface = structure.closed "bootloader interface" {menu = structure.field type.text {};};
  };
  editor_port = port {
    name = "environment.text_editor";
    adapter_cost = cost.activation;
  };
  audio_port = port {
    name = "audio.server";
    adapter_cost = cost.activation;
  };
  alpha_port = port {
    name = "alpha";
    adapter_cost = cost.activation;
    dependencies = {beta = type.adapter beta_port;};
  };
  beta_port = port {
    name = "beta";
    adapter_cost = cost.activation;
    dependencies = {alpha = type.adapter alpha_port;};
  };
in {
  machine = structure.closed "machine" {
    bootloader = structure.field (type.option (type.adapter bootloader_port)) {default = null;};
    kernel = structure.field (type.option (type.adapter kernel_port)) {default = null;};
    spare_kernels = structure.field (type.list (type.adapter kernel_port)) {default = [];};
    service_manager = structure.field (type.option (type.adapter service_manager_port)) {default = null;};
    audio = structure.field (type.option (type.adapter audio_port)) {default = null;};
    text_editors = structure.field (type.list (type.adapter editor_port)) {default = [];};
    alpha = structure.field (type.option (type.adapter alpha_port)) {default = null;};
    beta = structure.field (type.option (type.adapter beta_port)) {default = null;};
  };
  linux = adapter {
    port = kernel_port;
    name = "linux";
    settings = structure.closed "linux" {version = structure.field type.text {};};
    implementation = {settings, ...}: {interface.image = "vmlinuz-${settings.version}";};
  };
  stray_kernel = adapter {
    port = kernel_port;
    name = "stray_kernel";
    implementation = _: {
      interface.image = "vmlinuz";
      contributions = [(contribution service_manager_port {program = "stray";})];
    };
  };
  grub = adapter {
    port = bootloader_port;
    name = "grub_bios";
    receivers = [service_manager_port];
    implementation = {
      settings,
      dependencies,
      ...
    }: {
      interface.menu = "timeout=${toString settings.menu_timeout} linux=${dependencies.kernel.image}";
      contributions = [(contribution service_manager_port {program = "grub-menu-writer";})];
    };
  };
  runit = adapter {
    port = service_manager_port;
    name = "runit";
    implementation = {contributions, ...}: {interface.programs = map (entry: entry.program) contributions;};
  };
  pipewire = adapter {
    port = audio_port;
    name = "pipewire";
    receivers = [service_manager_port];
    implementation = _: {contributions = [(contribution service_manager_port {program = 3;})];};
  };
  neovim = adapter {
    port = editor_port;
    name = "neovim";
    implementation = _: {};
  };
  zed = adapter {
    port = editor_port;
    name = "zed";
    implementation = _: {};
  };
  alpha = adapter {
    port = alpha_port;
    name = "alpha";
    implementation = _: {};
  };
  beta = adapter {
    port = beta_port;
    name = "beta";
    implementation = _: {};
  };
}
