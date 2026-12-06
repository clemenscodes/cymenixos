{ core }:
let
  inherit (builtins)
    concatStringsSep
    elemAt
    head
    match
    tail
    ;
  inherit (core) process;
  lib = {
    concatMapStrings =
      function: elements: concatStringsSep "" (map function elements);
    optional = condition: element: if condition then [ element ] else [ ];
    optionalString = condition: text: if condition then text else "";
    optionals = condition: elements: if condition then elements else [ ];
  };
  appearance = import ../. {
    inherit process;
    packages = {
      inherit lib;
      coreutils = "/coreutils";
    };
  };
  none = {
    graphics_modes = [ ];
    font = null;
    background_image = null;
    theme = null;
  };
  outcome =
    settings:
    appearance {
      settings = none // settings;
      boot_directory = "/boot/cymenixos";
      menu_location = path: path;
    };
  step_record = step: {
    inherit (step) name predecessors;
    inherit (step.invocation) program;
    arguments = map (argument: argument.text) step.invocation.arguments;
  };
  font = {
    graphics_modes = [
      "1920x1080"
      "auto"
    ];
    font = "/fonts/unicode.pf2";
  };
  background = {
    background_image = "/images/menu.png";
  };
  theme = {
    theme = {
      directory = "/themes/dark";
      fonts = [ "bold.pf2" ];
      image_formats = [
        "png"
        "jpeg"
      ];
    };
  };
in
[
  {
    name = "an appearance without a font, a background and a theme is empty";
    outcome = outcome { };
    expectation = {
      text = "";
      steps = [ ];
    };
  }
  {
    name = "a font switches the menu to the graphical terminal";
    outcome = (outcome font).text;
    expectation = ''
      if [ "''${grub_platform}" = "efi" ]; then
        insmod efi_gop
        insmod efi_uga
      elif [ "''${grub_platform}" = "pc" ]; then
        insmod vbe
      fi
      if [ "''${grub_platform}" != "coreboot" ]; then
        insmod font
        insmod gfxterm
      fi
      if loadfont /boot/cymenixos/grub/font.pf2; then
        set gfxmode=1920x1080,auto
        set gfxpayload=keep
        if [ "''${serial_terminal}" = "present" ]; then
          terminal_output gfxterm serial
        else
          terminal_output gfxterm
        fi
      fi
    '';
  }
  {
    name = "a font is copied into the grub directory behind its creation";
    outcome = map step_record (outcome font).steps;
    expectation = [
      {
        name = "appearance_directory";
        predecessors = [ "activation" ];
        program = "/coreutils/bin/install";
        arguments = [
          "--directory"
          "/boot/cymenixos/grub"
        ];
      }
      {
        name = "appearance_font";
        predecessors = [ "appearance_directory" ];
        program = "/coreutils/bin/cp";
        arguments = [
          "--dereference"
          "--force"
          "/fonts/unicode.pf2"
          "/boot/cymenixos/grub/font.pf2"
        ];
      }
    ];
  }
  {
    name = "a background image stretches over the screen behind the entries";
    outcome = (outcome background).text;
    expectation = ''
      insmod png
      if background_image --mode 'stretch' /boot/cymenixos/grub/background.png; then
        set color_normal=white/black
        set color_highlight=black/white
      else
        set menu_color_normal=cyan/blue
        set menu_color_highlight=white/blue
      fi
    '';
  }
  {
    name = "a background image of the extension jpg loads the module jpeg";
    outcome =
      let
        result = outcome { background_image = "/images/menu.jpg"; };
      in
      {
        module = head (match "insmod ([a-z]+)\n.*" result.text);
        copy = (step_record (elemAt result.steps 1)).arguments;
      };
    expectation = {
      module = "jpeg";
      copy = [
        "--dereference"
        "--force"
        "/images/menu.jpg"
        "/boot/cymenixos/grub/background.jpg"
      ];
    };
  }
  {
    name = "a theme loads the modules of its images and every font of its own";
    outcome = (outcome theme).text;
    expectation = ''
      insmod png
      insmod jpeg
      set theme=/boot/cymenixos/grub/theme/theme.txt
      export theme
      loadfont /boot/cymenixos/grub/theme/bold.pf2
    '';
  }
  {
    name = "a theme is copied as a directory behind the creation of the directory";
    outcome = map step_record (tail (outcome theme).steps);
    expectation = [
      {
        name = "appearance_theme";
        predecessors = [ "appearance_directory" ];
        program = "/coreutils/bin/cp";
        arguments = [
          "--dereference"
          "--force"
          "--recursive"
          "--no-target-directory"
          "/themes/dark"
          "/boot/cymenixos/grub/theme"
        ];
      }
    ];
  }
  {
    name = "the menu reads a path relative to the mount point of the boot files";
    outcome =
      (appearance {
        settings = none // font;
        boot_directory = "/boot/cymenixos";
        menu_location = path: "(hd0)${path}";
      }).text;
    expectation = ''
      if [ "''${grub_platform}" = "efi" ]; then
        insmod efi_gop
        insmod efi_uga
      elif [ "''${grub_platform}" = "pc" ]; then
        insmod vbe
      fi
      if [ "''${grub_platform}" != "coreboot" ]; then
        insmod font
        insmod gfxterm
      fi
      if loadfont (hd0)/boot/cymenixos/grub/font.pf2; then
        set gfxmode=1920x1080,auto
        set gfxpayload=keep
        if [ "''${serial_terminal}" = "present" ]; then
          terminal_output gfxterm serial
        else
          terminal_output gfxterm
        fi
      fi
    '';
  }
]
