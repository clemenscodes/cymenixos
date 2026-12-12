{ cymenixos, ... }:
let
  inherit (builtins) elemAt head match;
  ports = {
    system = {
      storage.swap = {
        key = "system.storage.swap";
        dependencies = { };
      };
      startup.bootloader.key = "system.startup.bootloader";
    };
    flavors = {
      base.hierarchy.key = "flavors.(flavor).base.hierarchy";
      startup.initramfs.key = "flavors.(flavor).startup.initramfs";
    };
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
          btrfs-progs = "/btrfs-progs";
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
  texted_installation =
    (texted_linux.implementation {
      node = {
        file = {
          path = "/swap/swapfile";
          size = null;
        };
        resumption = "attempt";
      };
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
    };
  outcome = sized_outcome null;
  sized = sized_outcome "8G" "omission";
  step_record = step: {
    inherit (step) name predecessors;
    inherit (step.invocation) program;
    arguments = map (argument: argument.text) step.invocation.arguments;
  };
  omission = outcome "omission";
  attempt = outcome "attempt";
  value = index: (elemAt attempt.contributions index).value;
in
[
  {
    name = "a linux swap reaches the hierarchy, the initramfs and the bootloader";
    outcome = {
      port = linux.port.key;
      inherit (linux) name;
      receivers = map (receiver: receiver.key) linux.receivers;
    };
    expectation = {
      port = "system.storage.swap";
      name = "linux";
      receivers = [
        "flavors.(flavor).base.hierarchy"
        "flavors.(flavor).startup.initramfs"
        "system.startup.bootloader"
      ];
    };
  }
  {
    name = "a swap without resumption hands the initramfs no step";
    outcome = map (contribution: contribution.receiver.key) omission.contributions;
    expectation = [ "flavors.(flavor).base.hierarchy" ];
  }
  {
    name = "a swap file is switched on at the start with swapon";
    outcome = map step_record (head omission.contributions).value.steps.start;
    expectation = [
      {
        name = "swap /swap/swapfile";
        predecessors = [ "activation" ];
        program = "/util-linux/bin/swapon";
        arguments = [ "/swap/swapfile" ];
      }
    ];
  }
  {
    name = "a swap with resumption adds three receivers to the first one";
    outcome = map (contribution: contribution.receiver.key) attempt.contributions;
    expectation = [
      "flavors.(flavor).base.hierarchy"
      "flavors.(flavor).base.hierarchy"
      "system.startup.bootloader"
      "flavors.(flavor).startup.initramfs"
    ];
  }
  {
    name = "the location of the resumption is recorded before the start";
    outcome = map step_record (value 1).steps.preparation;
    expectation = [
      {
        name = "resumption /swap/swapfile location";
        predecessors = [ "runtime" ];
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
      resumption = (value 1).steps ? start;
      start = map (step: step.name) (head attempt.contributions).value.steps.start;
    };
    expectation = {
      resumption = false;
      start = [ "swap /swap/swapfile" ];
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
    outcome = (value 2).early_files;
    expectation = [
      {
        path = "/swap/resumption";
        source = "/var/lib/swap/resumption";
      }
    ];
  }
  {
    name = "the initramfs resumes once the block devices exist";
    outcome = {
      steps = map step_record (value 3).steps.resumption;
      inherit (value 3) contents;
    };
    expectation = {
      steps = [
        {
          name = "resumption /swap/swapfile";
          predecessors = [ "block_devices" ];
          program = "/swap-resumption/bin/swap-resumption";
          arguments = [ "/swap/resumption" ];
        }
      ];
      contents = [ "/shell" ];
    };
  }
  {
    name = "a swap file with a size is created where it is absent, then switched on";
    outcome = map step_record (head sized.contributions).value.steps.start;
    expectation = [
      {
        name = "swap /swap/swapfile file";
        predecessors = [ "activation" ];
        program = "/swap-file/bin/swap-file";
        arguments = [
          "/swap/swapfile"
          "8G"
        ];
      }
      {
        name = "swap /swap/swapfile";
        predecessors = [
          "activation"
          "swap /swap/swapfile file"
        ];
        program = "/util-linux/bin/swapon";
        arguments = [ "/swap/swapfile" ];
      }
    ];
  }
  {
    name = "a swap file without a size has nothing to install";
    outcome = (outcome "omission").interface.installation;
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
]
