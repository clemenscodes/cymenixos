{ core }:
let
  inherit (builtins)
    concatStringsSep
    elemAt
    head
    listToAttrs
    match
    readFile
    tail
    ;
  inherit (core) process;
  inherit (core.appearance) palette_text;
  lib = {
    concatMapStrings =
      function: elements: concatStringsSep "" (map function elements);
    optional = condition: element: if condition then [ element ] else [ ];
    optionalString = condition: text: if condition then text else "";
    optionals = condition: elements: if condition then elements else [ ];
  };
  appearance = import ../. {
    inherit process palette_text;
    packages = {
      inherit lib;
      coreutils = "/coreutils";
      callPackage = _: font: "/fonts/${toString font.size}${font.file}.pf2";
      writeTextDir = name: text: "/themes/generated/${name}\n${text}";
    };
  };
  color_entry = name: {
    inherit name;
    value = "#${name}";
  };
  color_set = names: listToAttrs (map color_entry names);
  terminal_colors = color_set [
    "black"
    "red"
    "green"
    "yellow"
    "blue"
    "magenta"
    "cyan"
    "white"
  ];
  window_colors = color_set [
    "focus"
    "rest"
  ];
  palette =
    color_set [
      "background"
      "foreground"
      "accent"
      "selection"
      "surface"
      "border"
      "shadow"
      "subtext"
      "hint"
      "highlight"
      "overlay"
    ]
    // {
      states = color_set [
        "error"
        "success"
        "warning"
      ];
      terminal = {
        regular_colors = terminal_colors;
        bright_colors = terminal_colors;
        borders = window_colors;
        tabs = window_colors;
        marks = [ ];
      };
    };
  flavor_theme = {
    inherit palette;
  };
  flavor_font = {
    file = "/iosevka/Iosevka.ttf";
    size = 16;
  };
  theme_text = palette_text palette (readFile ../foreign_code/theme.txt);
  none = {
    colors = {
      normal = null;
      highlight = null;
      menu = {
        normal = null;
        highlight = null;
      };
    };
    graphics_modes = [ ];
    font = null;
    background_image = null;
    menu_theme = null;
  };
  flavor_outcome =
    {
      settings ? { },
      theme ? null,
      font ? null,
    }:
    appearance {
      settings = none // settings;
      inherit theme font;
      boot_directory = "/boot/cymenixos";
      menu_location = path: path;
    };
  outcome = settings: flavor_outcome { inherit settings; };
  themed_outcome =
    settings:
    flavor_outcome {
      inherit settings;
      theme = flavor_theme;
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
    menu_theme = {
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
      background_image --mode 'stretch' /boot/cymenixos/grub/background.png
    '';
  }
  {
    name = "a declared colour sets its variable of GRUB, and an undeclared one keeps that of GRUB";
    outcome =
      (outcome {
        colors = none.colors // {
          normal = "white/black";
          menu = none.colors.menu // {
            highlight = "white/blue";
          };
        };
      }).text;
    expectation = ''
      set color_normal=white/black
      set menu_color_highlight=white/blue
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
    name = "the palette of the theme of the flavor fills the theme of the menu";
    outcome =
      let
        result = themed_outcome { };
      in
      {
        inherit (result) text;
        steps = map step_record result.steps;
      };
    expectation = {
      text = ''
        set theme=/boot/cymenixos/grub/theme/theme.txt
        export theme
      '';
      steps = [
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
          name = "appearance_theme";
          predecessors = [ "appearance_directory" ];
          program = "/coreutils/bin/cp";
          arguments = [
            "--dereference"
            "--force"
            "--recursive"
            "--no-target-directory"
            "/themes/generated/theme.txt\n${theme_text}"
            "/boot/cymenixos/grub/theme"
          ];
        }
      ];
    };
  }
  {
    name = "the theme of the menu colours its background, its entries and its selected entry";
    outcome = match (
      "desktop-color: \"#background\"\n.*"
      + "item_color = \"#foreground\"\n  selected_item_color = \"#accent\"\n.*"
    ) theme_text;
    expectation = [ ];
  }
  {
    name = "stated colours of the menu win over the palette of the theme";
    outcome =
      (themed_outcome {
        colors = none.colors // {
          normal = "white/black";
        };
      }).text;
    expectation = "set color_normal=white/black\n";
  }
  {
    name = "a stated theme of the menu wins over the palette of the theme";
    outcome = map step_record (tail (themed_outcome theme).steps);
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
    name = "the monospace font of the flavor becomes the font of the menu";
    outcome = map step_record (flavor_outcome { font = flavor_font; }).steps;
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
          "/fonts/16/iosevka/Iosevka.ttf.pf2"
          "/boot/cymenixos/grub/font.pf2"
        ];
      }
    ];
  }
  {
    name = "a stated font wins over the monospace font of the flavor";
    outcome =
      (elemAt
        (flavor_outcome {
          settings = font;
          font = flavor_font;
        }).steps
        1
      ).invocation.arguments;
    expectation = map process.argument.text [
      "--dereference"
      "--force"
      "/fonts/unicode.pf2"
      "/boot/cymenixos/grub/font.pf2"
    ];
  }
  {
    name = "the menu reads a path relative to the mount point of the boot files";
    outcome =
      (appearance {
        settings = none // font;
        theme = null;
        font = null;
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
