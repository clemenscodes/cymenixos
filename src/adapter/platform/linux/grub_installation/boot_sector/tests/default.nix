_:
let
  inherit (builtins) match;
  installation = import ../. {
    coreutils = "/coreutils";
    writeShellApplication = application: application;
    boot_image = "/boot.img";
    core_image = "/core.img";
  };
  presence = pattern: match pattern installation.text != null;
in
[
  {
    name = "the installation is a program with coreutils";
    outcome = {
      inherit (installation) name runtimeInputs;
    };
    expectation = {
      name = "grub-bios-installation";
      runtimeInputs = [ "/coreutils" ];
    };
  }
  {
    name = "the installation names its boot image and its core image before its script";
    outcome = presence "boot_image=/boot.img\ncore_image=/core.img\ndisk=.*";
    expectation = true;
  }
]
