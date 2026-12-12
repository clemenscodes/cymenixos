{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep readFile replaceStrings;
  inherit (packages)
    coreutils
    findutils
    gnused
    hyprlock
    procps
    lib
    writeShellApplication
    writeText
    ;
  inherit (lib)
    escapeShellArg
    fixedWidthNumber
    getExe
    optional
    optionalString
    ;
  inherit (cymenixos)
    adapter
    contribution
    error
    packages
    ports
    structure
    type
    ;
  inherit (structure) field option_field;
  inherit (ports.flavors.session) desktop;
  inherit (ports.flavors.security.authentication) stack;
  template = readFile ./foreign_code/hyprlock.conf;
  lock_template = readFile ./foreign_code/lock.sh;
  authentication_service = {
    name = "hyprlock";
    session = null;
  };
  default_palette = {
    background = "000000";
    foreground = "ffffff";
    accent = "808080";
    selection = "333333";
    error = "cc2222";
    warning = "cc8822";
  };
  default_font = "Sans";
  default_label_size = 16;
  default_date_format = "%x";
  clock_texts = {
    twelve_hour_cycle = "$TIME12";
    twenty_four_hour_cycle = "$TIME";
  };
  default_placeholder = "<i>Input Password</i>";
  presences = type.enumeration [
    "presence"
    "absence"
  ];
  booleans = {
    presence = "true";
    absence = "false";
  };
  cursor_absences = {
    presence = "false";
    absence = "true";
  };
  failure_texts = {
    presence = "<i>$FAIL <b>($ATTEMPTS)</b></i>";
    absence = "<i>$FAIL</i>";
  };
  hex = color: replaceStrings [ "#" ] [ "" ] color;
  hyprlang_text = text: replaceStrings [ "#" ] [ "##" ] text;
  fractional_grace =
    grace:
    let
      inherit (grace) milliseconds;
    in
    milliseconds / 1000 * 1000 != milliseconds;
  grace_error =
    grace:
    error.mismatch.type {
      path = [
        "grace"
        "milliseconds"
      ];
      expectation = "a grace of whole seconds, as hyprlock counts seconds";
      finding = "${toString grace.milliseconds} milliseconds";
    };
  fraction =
    percent:
    let
      whole = percent / 100;
      rest = percent - whole * 100;
    in
    "${toString whole}.${fixedWidthNumber 2 rest}";
  date_program = "${coreutils}/bin/date";
  avatar_text = avatar: accent: ''

    image {
      monitor=
      path=${avatar.path}
      size=${toString avatar.size}
      border_color=rgb(${accent})
      position=0, 75
      halign=center
      valign=center
    }
  '';
  label_text =
    {
      text,
      size,
      position,
      alignment,
      color,
      font,
    }:
    ''

      label {
        monitor=
        text=${text}
        color=rgb(${color})
        font_size=${toString size}
        font_family=${font}
        position=${position}
        halign=${alignment}
        valign=top
      }
    '';
  date_format =
    date: region:
    if date.format != null then
      date.format
    else if region != null && region.clock.patterns.date != null then
      region.clock.patterns.date
    else
      default_date_format;
  time_locale =
    region:
    optionalString (
      region != null
    ) "LC_TIME=${escapeShellArg region.formats.time} ";
  date_command =
    region: format:
    let
      date_argument = escapeShellArg "+${format}";
      date_invocation = "${time_locale region}${date_program} ${date_argument}";
    in
    hyprlang_text date_invocation;
  time_pattern =
    region: if region == null then null else region.clock.patterns.time;
  clock_text =
    region:
    if time_pattern region != null then
      "cmd[update:1000] ${date_command region (time_pattern region)}"
    else if region != null && region.clock.hour_cycle != null then
      clock_texts.${region.clock.hour_cycle}
    else
      clock_texts.twenty_four_hour_cycle;
  label_texts =
    {
      node,
      color,
      font,
      region,
    }:
    let
      font_size = font.size or default_label_size;
      label_size = element: if element.size == null then font_size else element.size;
      label =
        element: arguments:
        optionalString (element != null) (
          label_text (
            arguments
            // {
              size = label_size element;
              font = font.family or default_font;
              inherit color;
            }
          )
        );
      date_text = date_command region (date_format node.date region);
    in
    concatStringsSep "" [
      (label node.keyboard_layout {
        text = "Layout: $LAYOUT";
        position = "30, -30";
        alignment = "left";
      })
      (label node.clock {
        text = clock_text region;
        position = "-30, 0";
        alignment = "right";
      })
      (label node.date {
        text = "cmd[update:60000] ${date_text}";
        position = "-30, -150";
        alignment = "right";
      })
    ];
  placeholder_text =
    placeholder: palette:
    let
      text = if placeholder.text == null then "" else hyprlang_text placeholder.text;
      account_span = "<span foreground=\"##${hex palette.accent}\">$USER</span>";
      account_presence = placeholder.account_name == "presence";
      account_name = optionalString account_presence account_span;
      foreground = "##${hex palette.foreground}";
    in
    if placeholder.text == null && account_name == "" then
      default_placeholder
    else
      "<span foreground=\"${foreground}\"><i>${text}</i>${account_name}</span>";
  dimensions = structure "hyprlock input field size" {
    width = field type.integer { default = 400; };
    height = field type.integer { default = 90; };
  };
  outline = structure "hyprlock input field outline" {
    thickness = field type.integer { default = 4; };
  };
  dots = structure "hyprlock input field dots" {
    size = field type.integer { default = 25; };
    spacing = field type.integer { default = 20; };
  };
  input_field = structure "hyprlock input field" {
    size = field dimensions { default = { }; };
    outline = field outline { default = { }; };
    dots = field dots { default = { }; };
    fade = field presences { default = "presence"; };
    attempt_count = field presences { default = "absence"; };
  };
  avatar = structure "hyprlock avatar" {
    path = field type.text { };
    size = field type.integer { default = 150; };
  };
  blur = structure "hyprlock background blur" {
    passes = field type.integer { default = 0; };
  };
  background = structure "hyprlock background" {
    blur = field blur { default = { }; };
  };
in
adapter {
  port = desktop.lock.screen;
  name = "hyprlock";
  settings = structure "hyprlock" {
    avatar = option_field avatar;
    background = field background { default = { }; };
    input_field = field input_field { default = { }; };
  };
  receivers = [
    stack
    ports.preferences
  ];
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      text_font_concern = cymenixos.concern {
        port = ports.flavors.appearance.fonts.text;
        interface = dependencies.fonts.text;
        exception = node.appearance.fonts.text;
        path = [
          "appearance"
          "fonts"
          "text"
        ];
      };
      text_font = text_font_concern.value;
      font = text_font.family or default_font;
      region_concern = cymenixos.concern {
        port = ports.flavors.region;
        interface = dependencies.region;
        exception = node.region;
        path = [ "region" ];
      };
      region = region_concern.value;
      labels = label_texts {
        inherit node region;
        color = hex palette.foreground;
        font = text_font;
      };
      palette =
        if theme == null then
          default_palette
        else
          {
            inherit (theme.palette)
              background
              foreground
              accent
              selection
              ;
            error = theme.palette.states.error;
            warning = theme.palette.states.warning;
          };
      avatar_block =
        if settings.avatar == null then
          ""
        else
          avatar_text settings.avatar (hex palette.accent);
      inherit (settings) input_field;
      inherit (dependencies) directories;
      wallpaper_directory =
        if directories == null then "" else directories.paths.wallpapers or "";
      wallpapers =
        if node.background.picture == "random_wallpaper" then
          wallpaper_directory
        else
          "";
      configuration = writeText "hyprlock.conf" (
        replaceStrings
          [
            "@cursor_absence@"
            "@blur_passes@"
            "@labels@"
            "@avatar@"
            "@field_width@"
            "@field_height@"
            "@outline_thickness@"
            "@dots_size@"
            "@dots_spacing@"
            "@font@"
            "@fade@"
            "@placeholder@"
            "@failure@"
            "@base@"
            "@text@"
            "@accent@"
            "@surface@"
            "@red@"
            "@yellow@"
          ]
          [
            cursor_absences.${node.cursor}
            (toString settings.background.blur.passes)
            labels
            avatar_block
            (toString input_field.size.width)
            (toString input_field.size.height)
            (toString input_field.outline.thickness)
            (fraction input_field.dots.size)
            (fraction input_field.dots.spacing)
            font
            booleans.${input_field.fade}
            (placeholder_text node.placeholder palette)
            failure_texts.${input_field.attempt_count}
            (hex palette.background)
            (hex palette.foreground)
            (hex palette.accent)
            (hex palette.selection)
            (hex palette.error)
            (hex palette.warning)
          ]
          template
      );
      lock_text =
        replaceStrings
          [ "@wallpapers@" "@configuration@" "@grace@" ]
          [
            wallpapers
            "${configuration}"
            (toString (node.grace.milliseconds / 1000))
          ]
          lock_template;
      lock = writeShellApplication {
        name = "lock-screen";
        runtimeInputs = [
          coreutils
          findutils
          gnused
          hyprlock
          procps
        ];
        text = lock_text;
      };
      grace_errors = optional (fractional_grace node.grace) (grace_error node.grace);
    in
    {
      errors =
        theme_concern.errors
        ++ text_font_concern.errors
        ++ region_concern.errors
        ++ grace_errors;
      interface.command = getExe lock;
      contributions = [
        (contribution stack { services = [ authentication_service ]; })
        (contribution ports.preferences {
          programs = [
            hyprlock
            lock
          ];
        })
      ];
    };
}
