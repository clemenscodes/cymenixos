{
  core,
  platform,
}: let
  inherit (platform) adapters;
  configuration = {
    hardware = {
      firmware = "libreboot";
      model = adapters.hardware_model.qemu {};
    };
    startup = {
      bootloader = adapters.bootloader.grub_libreboot {menu_timeout = 1;};
      kernel = adapters.kernel.linux {};
      initramfs = adapters.initramfs.cpio {};
    };
    services = {
      service_manager = adapters.service_manager.runit {};
      terminal_login = adapters.terminal_login.agetty {terminals = ["ttyS0"];};
    };
    storage.root = adapters.file_system.ext4 {
      mount_point = "/";
      label = "root";
    };
    identity = adapters.identity.linux {host_name = "cymenixos";};
  };
  machine = platform.machine configuration;
in [
  {
    name = "a machine of the platform Linux assembles without errors";
    outcome = map core.error.description machine.errors;
    expectation = [];
  }
  {
    name = "the boot entry of a generation states the parameters of its hardware and the init of its activation";
    outcome = map (parameter: builtins.substring 0 5 parameter) machine.generation.parameters;
    expectation = ["conso" "init="];
  }
  {
    name = "the menu of the GRUB of Libreboot keeps the graphics mode of the payload";
    outcome = builtins.match ".*set gfxpayload=keep.*" machine.bootloader.entry_template != null;
    expectation = true;
  }
  {
    name = "a machine runs a program service of its own as a node of its assembly";
    outcome =
      builtins.elem "services.program_service" (map (entry: entry.port_name)
        (platform.machine (configuration
          // {
            services =
              configuration.services
              // {
                program_services = [
                  (adapters.program_service.plan_service {
                    name = "probe";
                    handoff = core.process.invocation "/bin/true" [];
                  })
                ];
              };
          }))
    .outcome
    .machine
    .manifest);
    expectation = true;
  }
  {
    name = "services without a service manager miss a field";
    outcome = (platform.machine (configuration // {services = {terminal_login = adapters.terminal_login.agetty {};};})).errors;
    expectation = [
      {
        variant = "missing_field";
        path = ["services" "service_manager"];
        structure_name = "services";
      }
    ];
  }
  {
    name = "a place of the kernel refuses a bootloader";
    outcome = map (entry: entry.variant) (platform.machine (configuration // {startup = configuration.startup // {kernel = adapters.bootloader.grub_libreboot {};};})).errors;
    expectation = ["port_mismatch"];
  }
]
