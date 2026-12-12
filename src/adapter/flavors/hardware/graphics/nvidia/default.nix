{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep readFile;
  inherit (cymenixos.packages)
    callPackage
    egl-gbm
    egl-wayland
    egl-wayland2
    jq
    lib
    linuxPackages
    pkgsi686Linux
    writeShellApplication
    ;
  inherit (lib) getExe optional;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    structure
    type
    ;
  inherit (structure) field list_field;
  kernel_module = structure "nvidia kernel module" {
    patches = list_field type.derivation;
  };
  activation_states = type.enumeration [
    "activation"
    "omission"
  ];
  display = structure "nvidia display" {
    modesetting = field activation_states { default = "activation"; };
    framebuffer = field activation_states { default = "activation"; };
  };
  parameter_values = {
    activation = "1";
    omission = "0";
  };
  device_rules = callPackage ./devices { };
  external_platforms = [
    egl-gbm
    egl-wayland
    egl-wayland2
  ];
  i686_external_platforms = [
    pkgsi686Linux.egl-gbm
    pkgsi686Linux.egl-wayland
    pkgsi686Linux.egl-wayland2
  ];
  module_names = [
    "nvidia"
    "nvidia_modeset"
    "nvidia_drm"
    "nvidia_uvm"
  ];
  refused_modules = [
    "nouveau"
    "nova_core"
    "nvidiafb"
  ];
  library_directory = package: "${package}/lib";
in
adapter {
  port = ports.flavors.hardware.graphics;
  name = "nvidia";
  receivers = [
    ports.flavors.startup.kernel
    ports.flavors.hardware.devices
    ports.flavors.base.hierarchy
  ];
  settings = structure "nvidia" {
    branch = field type.text { default = "latest"; };
    kernel_module = field kernel_module { default = { }; };
    display = field display { default = { }; };
    persistence = field type.boolean { default = false; };
    i686 = field type.boolean { default = false; };
  };
  implementation =
    { settings, ... }:
    let
      inherit (settings)
        branch
        display
        persistence
        i686
        ;
      driver = linuxPackages.nvidiaPackages.${branch};
      i686_programs = optional i686 (
        cymenixos.linux.i686_layout ([ driver.lib32 ] ++ i686_external_platforms)
      );
      library_directories = [
        (library_directory driver)
      ]
      ++ optional i686 (library_directory driver.lib32);
      load_program = writeShellApplication {
        name = "graphics-load";
        runtimeInputs = [
          driver.bin
          jq
        ];
        text = readFile ./load.sh;
      };
      session_variables = [
        {
          name = "LD_LIBRARY_PATH";
          separator = ":";
          value = concatStringsSep ":" library_directories;
        }
      ];
      persistence_invocation = process.invocation "${driver.bin}/bin/nvidia-smi" [
        "--persistence-mode=1"
      ];
      persistence_steps = optional persistence (
        process.step "nvidia_persistence" persistence_invocation {
          predecessors = [ "kernel_modules" ];
        }
      );
      module_set = {
        path = [
          "nvidiaPackages"
          branch
          "open"
        ];
        inherit (settings.kernel_module) patches;
      };
    in
    {
      interface = {
        inherit session_variables;
        vulkan = "presence";
        commands.load = getExe load_program;
      };
      contributions = [
        (contribution ports.flavors.startup.kernel {
          parameters = [
            "nvidia-drm.modeset=${parameter_values.${display.modesetting}}"
            "nvidia-drm.fbdev=${parameter_values.${display.framebuffer}}"
          ];
          modules = {
            sets = [ module_set ];
            start = module_names;
            refusals = refused_modules;
            configuration = [ "softdep nvidia post: nvidia-uvm" ];
          };
        })
        (contribution ports.flavors.hardware.devices {
          rules.derivations = [ device_rules ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ driver ] ++ external_platforms ++ i686_programs;
          package_outputs = [
            "out"
            "bin"
            "firmware"
          ];
          inherit session_variables;
          configuration_files = [
            {
              path = "/etc/OpenCL/vendors/nvidia.icd";
              source = "${driver}/etc/OpenCL/vendors/nvidia.icd";
            }
          ];
          steps.start = persistence_steps;
        })
      ];
    };
}
