{ platform }:
let
  inherit (platform) boot_menu;
  hierarchy = {
    parameters = [ "console=ttyS0" ];
  };
  bootloader = mount_point: {
    menu = {
      path = "/boot/grub/grub.cfg";
      header = "set timeout=0\n";
      entry_template = "@title@|@kernel@|@initramfs@|@parameters@\n";
    };
    files = {
      directory = "/boot/cymenixos";
      inherit mount_point;
    };
  };
  menu =
    mount_point:
    boot_menu.menu {
      bootloader = bootloader mount_point;
      hierarchies = {
        console = hierarchy;
        gaming = hierarchy;
        desktop = hierarchy;
      };
      default_flavor = "gaming";
    };
  root_menu = menu "/";
  boot_partition_menu = menu "/boot/";
in
[
  {
    name = "the default flavor comes first and every other flavor after it";
    outcome = root_menu.flavor_order;
    expectation = [
      "gaming"
      "console"
      "desktop"
    ];
  }
  {
    name = "a path keeps its place below a mount point at the root";
    outcome = boot_menu.location "/" "/boot/grub/grub.cfg";
    expectation = "/boot/grub/grub.cfg";
  }
  {
    name = "a path loses the mount point of the boot files";
    outcome = boot_menu.location "/boot/" "/boot/grub/grub.cfg";
    expectation = "/grub/grub.cfg";
  }
  {
    name = "every flavor has an entry with its boot files and its activation";
    outcome = boot_partition_menu.text;
    expectation =
      "set timeout=0\n"
      + "cymenixos 1 gaming|/cymenixos/@generation_name@/gaming/kernel|"
      + "/cymenixos/@generation_name@/gaming/initramfs|"
      + "console=ttyS0 init=@generation@/flavors/gaming/activation\n"
      + "cymenixos 1 console|/cymenixos/@generation_name@/console/kernel|"
      + "/cymenixos/@generation_name@/console/initramfs|"
      + "console=ttyS0 init=@generation@/flavors/console/activation\n"
      + "cymenixos 1 desktop|/cymenixos/@generation_name@/desktop/kernel|"
      + "/cymenixos/@generation_name@/desktop/initramfs|"
      + "console=ttyS0 init=@generation@/flavors/desktop/activation\n";
  }
  {
    name = "a mount point without a trailing slash gives the same path";
    outcome = boot_menu.location "/boot" "/boot/grub/grub.cfg";
    expectation = "/grub/grub.cfg";
  }
  {
    name = "a path that only starts with the letters of the mount point stays whole";
    outcome = boot_menu.location "/boot" "/bootstrap/kernel";
    expectation = "/bootstrap/kernel";
  }
  {
    name = "the mount point itself is the root of the boot files";
    outcome = boot_menu.location "/boot" "/boot";
    expectation = "/";
  }
  {
    name = "a default flavor the machine lacks comes nowhere";
    outcome = boot_menu.flavor_order {
      flavor_names = [ "console" ];
      default_flavor = "gaming";
    };
    expectation = [ "console" ];
  }
  {
    name = "the activation parameter starts the activation of the flavor";
    outcome = boot_menu.activation_parameter "/generation" "console";
    expectation = "init=/generation/flavors/console/activation";
  }
]
