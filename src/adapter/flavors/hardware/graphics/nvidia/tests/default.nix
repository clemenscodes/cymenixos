{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    elemAt
    filter
    head
    match
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/hardware/graphics";
  inherit (node.adapters) nvidia;
  patch = derivation {
    name = "module.patch";
    system = "x86_64-linux";
    builder = "/bin/sh";
  };
  outcome =
    value:
    nvidia.implementation {
      node = { };
      settings = filling {
        type = nvidia.settings;
        inherit value;
      };
      contributions = [ ];
      dependencies = { };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  contribution_value =
    value: index: (elemAt (outcome value).contributions index).value;
  kernel = value: contribution_value value 0;
  devices = value: contribution_value value 1;
  hierarchy = value: contribution_value value 2;
  receiver_key = contribution: contribution.receiver.key;
  store_name = path: head (match "/nix/store/[a-z0-9]+-([^/]*).*" "${path}");
  program_names = value: map store_name (hierarchy value).programs;
  library_path =
    value:
    let
      named = variable: variable.name == "LD_LIBRARY_PATH";
    in
    (head (filter named (hierarchy value).session_variables)).value;
  driver_library = "/nix/store/[a-z0-9]+-nvidia-x11-[^/]+";
  step_view = step: {
    inherit (step) name predecessors;
    arguments = map (argument: argument.text) step.invocation.arguments;
  };
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = nvidia.settings;
        inherit value;
      }
    );
in
[
  {
    name = "nvidia contributes to the kernel, the devices and the hierarchy";
    outcome = map receiver_key (outcome { }).contributions;
    expectation = [
      "flavors.(flavor).startup.kernel"
      "flavors.(flavor).hardware.devices"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "the kernel builds the open modules of the branch latest by default with no patch";
    outcome = (kernel { }).modules.sets;
    expectation = [
      {
        path = [
          "nvidiaPackages"
          "latest"
          "open"
        ];
        patches = [ ];
      }
    ];
  }
  {
    name = "a branch and the patches of the module reach the set the kernel builds";
    outcome =
      (kernel {
        branch = "production";
        kernel_module.patches = [ patch ];
      }).modules.sets;
    expectation = [
      {
        path = [
          "nvidiaPackages"
          "production"
          "open"
        ];
        patches = [ patch ];
      }
    ];
  }
  {
    name =
      "the kernel loads the four modules of nvidia, refuses nouveau, nova_core and"
      + " nvidiafb, and starts the modesetting of nvidia-drm";
    outcome = {
      inherit (kernel { }) parameters;
      inherit ((kernel { }).modules) start refusals configuration;
    };
    expectation = {
      parameters = [
        "nvidia-drm.modeset=1"
        "nvidia-drm.fbdev=1"
      ];
      start = [
        "nvidia"
        "nvidia_modeset"
        "nvidia_drm"
        "nvidia_uvm"
      ];
      refusals = [
        "nouveau"
        "nova_core"
        "nvidiafb"
      ];
      configuration = [ "softdep nvidia post: nvidia-uvm" ];
    };
  }
  {
    name = "the devices receive the rules that create the device files of nvidia";
    outcome = map store_name (devices { }).rules.derivations;
    expectation = [ "60-nvidia.rules" ];
  }
  {
    name =
      "the hierarchy places the driver, its programs, its firmware and the external"
      + " platforms of EGL for Wayland and GBM at the paths of the FHS";
    outcome = map (name: match "(nvidia-x11|egl-[a-z0-9]+)-.*" name != null) (
      program_names { }
    );
    expectation = [
      true
      true
      true
      true
    ];
  }
  {
    name =
      "the hierarchy installs the libraries, the programs and the firmware of the driver,"
      + " which installs its programs alone by default";
    outcome = (hierarchy { }).package_outputs;
    expectation = [
      "out"
      "bin"
      "firmware"
    ];
  }
  {
    name = "the libraries of the driver are in the path of the libraries of every session";
    outcome =
      match "/nix/store/[a-z0-9]+-nvidia-x11-[^/]+/lib" (library_path { }) != null;
    expectation = true;
  }
  {
    name =
      "nvidia offers the variables it gives every session, the presence of Vulkan"
      + " and the command of the load";
    outcome =
      let
        inherit (outcome { }) interface;
      in
      {
        variables = interface.session_variables == (hierarchy { }).session_variables;
        inherit (interface) vulkan;
        load = baseNameOf interface.commands.load;
      };
    expectation = {
      variables = true;
      vulkan = "presence";
      load = "graphics-load";
    };
  }
  {
    name = "drivers of 32 bits add one layout of 32 bits and their libraries";
    outcome = {
      layout =
        match ".*i686-drivers" (
          builtins.toString (program_names {
            i686 = true;
          })
        ) != null;
      libraries =
        match "${driver_library}/lib:${driver_library}-lib32/lib" (library_path {
          i686 = true;
        }) != null;
    };
    expectation = {
      layout = true;
      libraries = true;
    };
  }
  {
    name = "the vendor of OpenCL is a file below /etc/OpenCL/vendors";
    outcome = map (file: file.path) (hierarchy { }).configuration_files;
    expectation = [ "/etc/OpenCL/vendors/nvidia.icd" ];
  }
  {
    name = "without persistence nvidia states no step";
    outcome = (hierarchy { }).steps.start;
    expectation = [ ];
  }
  {
    name = "persistence turns on the mode of persistence once the modules are loaded";
    outcome = map step_view (hierarchy { persistence = true; }).steps.start;
    expectation = [
      {
        name = "nvidia_persistence";
        predecessors = [ "kernel_modules" ];
        arguments = [ "--persistence-mode=1" ];
      }
    ];
  }
  {
    name = "a patch of the module that is text is refused";
    outcome = setting_variants { kernel_module.patches = [ "fix.patch" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting that nvidia does not declare is refused";
    outcome = setting_variants { open = false; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a display that omits the modesetting and the framebuffer starts without them";
    outcome =
      (kernel {
        display = {
          modesetting = "omission";
          framebuffer = "omission";
        };
      }).parameters;
    expectation = [
      "nvidia-drm.modeset=0"
      "nvidia-drm.fbdev=0"
    ];
  }
  {
    name = "a modesetting that nvidia guesses is no state";
    outcome = setting_variants { display.modesetting = "guess"; };
    expectation = [ "type_mismatch" ];
  }
]
