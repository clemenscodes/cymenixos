{ cymenixos, ... }:
let
  inherit (builtins)
    elemAt
    filter
    head
    length
    match
    ;
  ports.system.storage.swap = {
    key = "system.storage.swap";
    dependencies = { };
  };
  lib = {
    optionals = condition: elements: if condition then elements else [ ];
    optional = condition: element: if condition then [ element ] else [ ];
    optionalString = condition: text: if condition then text else "";
  };
  adapter =
    writeShellApplication:
    import ../. {
      cymenixos = cymenixos // {
        inherit ports;
        packages = {
          coreutils = "/coreutils";
          e2fsprogs = "/e2fsprogs";
          gawk = "/gawk";
          runtimeShellPackage = "/shell";
          util-linux = "/util-linux";
          inherit writeShellApplication;
          lib = lib // {
            escapeShellArg = text: "'${text}'";
          };
        };
      };
    };
  linux = adapter (application: "/${application.name}");
  texted_linux = adapter (
    application: "/${application.name}\n${application.text}"
  );
  root_file_system = {
    mount_point = "/";
    subvolumes = { };
    swap_file = null;
  };
  swap_file_system = {
    mount_point = null;
    subvolumes.swap.mount_point = "/swap";
    swap_file = {
      creation = "/format-swap-file-creation";
      offset = "/format-swap-file-offset";
    };
  };
  linux_dependencies = {
    partition_file_systems."system.root" = root_file_system;
    volume_file_systems = { };
  };
  format_dependencies = linux_dependencies // {
    volume_file_systems."system.vault.swap" = swap_file_system;
  };
  texted_outcome =
    dependencies:
    texted_linux.implementation {
      node = {
        file = {
          path = "/swap/swapfile";
          size = "8G";
        };
        resumption = true;
      };
      inherit dependencies;
    };
  texted_programs =
    dependencies:
    let
      result = texted_outcome dependencies;
      start = (head result.interface.realization.root).phases.start;
      preparation = (elemAt result.interface.realization.root 1).phases.preparation;
    in
    {
      file = (head start).program;
      location = (head preparation).program;
    };
  texted_installation =
    (texted_linux.implementation {
      node = {
        file = {
          path = "/swap/swapfile";
          size = null;
        };
        resumption = true;
      };
      dependencies = linux_dependencies;
    }).interface.installation;
  sized_outcome =
    size: resumption:
    linux.implementation {
      node = {
        file = {
          path = "/swap/swapfile";
          inherit size;
        };
        inherit resumption;
      };
      dependencies = linux_dependencies;
    };
  outcome = sized_outcome null;
  sized = sized_outcome "8G" false;
  invocation_record = invocation: {
    inherit (invocation) program;
    arguments = map (argument: argument.text) invocation.arguments;
  };
  omission = outcome false;
  attempt = outcome true;
  root_value = index: elemAt attempt.interface.realization.root index;
  channel_value = channel: head attempt.interface.realization.${channel};
  channel_presence =
    result: channel: result.interface.realization.${channel} != [ ];
  offered_channels = result: filter (channel_presence result) linux.realizations;
in
[
  {
    name = "a linux swap offers the channels root, early and boot of linux";
    outcome = {
      port = linux.port.key;
      inherit (linux) name realizations kernel_interfaces;
    };
    expectation = {
      port = "system.storage.swap";
      name = "linux";
      realizations = [
        "root"
        "early"
        "boot"
      ];
      kernel_interfaces = [ "linux" ];
    };
  }
  {
    name = "a swap without resumption hands the initramfs the path of its file alone";
    outcome = omission.interface.realization.early;
    expectation = [ { required_paths = [ "/swap/swapfile" ]; } ];
  }
  {
    name = "a swap file is switched on at the start with swapon";
    outcome = map invocation_record (head omission.interface.realization.root)
    .phases.start;
    expectation = [
      {
        program = "/util-linux/bin/swapon";
        arguments = [ "/swap/swapfile" ];
      }
    ];
  }
  {
    name = "a swap with resumption adds a second root value, the boot and the early start";
    outcome = {
      channels = offered_channels attempt;
      root_count = length attempt.interface.realization.root;
    };
    expectation = {
      channels = [
        "root"
        "early"
        "boot"
      ];
      root_count = 2;
    };
  }
  {
    name = "the location of the resumption is recorded in the preparation, before the start";
    outcome = map invocation_record (root_value 1).phases.preparation;
    expectation = [
      {
        program = "/swap-location/bin/swap-location";
        arguments = [
          "/swap/swapfile"
          "/var/lib/swap/resumption"
        ];
      }
    ];
  }
  {
    name = "the start never resumes, since its file systems are mounted for writing already";
    outcome = {
      resumption = (root_value 1).phases ? start;
      start = map (invocation: invocation.program) (root_value 0).phases.start;
    };
    expectation = {
      resumption = false;
      start = [ "/util-linux/bin/swapon" ];
    };
  }
  {
    name = "an installation with resumption records the location of the swap file in the root";
    outcome =
      let
        installation = texted_installation;
        probe_pattern =
          ".*if [[] -e \"[$]root\"'/swap/swapfile' []] &&\n"
          + " *[[] ! -e \"[$]root\"'/var/lib/swap/resumption' []]; then\n"
          + " *exit 4\n.*";
        creation_pattern =
          ".*swap-location \"[$]root\"'/swap/swapfile' "
          + "\"[$]root\"'/var/lib/swap/resumption'\n.*";
      in
      {
        probe = match probe_pattern installation.probe != null;
        creation = match creation_pattern installation.creation != null;
        file = match ".*swap-file.*" installation.creation != null;
      };
    expectation = {
      probe = true;
      creation = true;
      file = false;
    };
  }
  {
    name = "the bootloader receives the location of the resumption as an early file";
    outcome = (channel_value "boot").early_files;
    expectation = [
      {
        path = "/swap/resumption";
        source = "/var/lib/swap/resumption";
      }
    ];
  }
  {
    name = "the initramfs resumes in the phase of the resumption, once the block devices exist";
    outcome = {
      resumption = map invocation_record (channel_value "early").phases.resumption;
      inherit (channel_value "early") contents;
    };
    expectation = {
      resumption = [
        {
          program = "/swap-resumption/bin/swap-resumption";
          arguments = [ "/swap/resumption" ];
        }
      ];
      contents = [ "/shell" ];
    };
  }
  {
    name = "a swap file with a size is created where it is absent, then switched on";
    outcome = map invocation_record (head sized.interface.realization.root)
    .phases.start;
    expectation = [
      {
        program = "/swap-file/bin/swap-file";
        arguments = [
          "/swap/swapfile"
          "8G"
        ];
      }
      {
        program = "/util-linux/bin/swapon";
        arguments = [ "/swap/swapfile" ];
      }
    ];
  }
  {
    name = "a swap file without a size has nothing to install";
    outcome = (outcome false).interface.installation;
    expectation = null;
  }
  {
    name = "a swap file with a size states the programs of its installation";
    outcome = sized.interface.installation;
    expectation = {
      probe = "/swap-probe/bin/swap-probe";
      creation = "/swap-creation/bin/swap-creation";
    };
  }
  {
    name = "a swap file on a format without tools of its own is made and located by Linux";
    outcome =
      let
        programs = texted_programs linux_dependencies;
        creation_pattern = ".*mkswap.*/bin/swap-file-creation \"[$]swap_file\".*";
        offset_pattern = ".*filefrag.*/bin/swap-file-offset \"[$]swap_file\".*";
      in
      {
        creation = match creation_pattern programs.file != null;
        offset = match offset_pattern programs.location != null;
      };
    expectation = {
      creation = true;
      offset = true;
    };
  }
  {
    name = "a swap file takes the tools of the file system at the deepest mount point above it";
    outcome =
      let
        programs = texted_programs format_dependencies;
        creation_pattern = ".*/format-swap-file-creation \"[$]swap_file\".*";
        offset_pattern = ".*/format-swap-file-offset \"[$]swap_file\".*";
      in
      {
        creation = match creation_pattern programs.file != null;
        offset = match offset_pattern programs.location != null;
      };
    expectation = {
      creation = true;
      offset = true;
    };
  }
]
