{ cymenixos, platform }:
let
  inherit (cymenixos) filling;
  inherit (cymenixos.appearance) palette_text;
  inherit (cymenixos.packages)
    lazygit
    lib
    starship
    substitute
    writeText
    yaziPlugins
    ;
  inherit (lib) getExe;
  inherit (builtins)
    attrNames
    elem
    match
    readFile
    replaceStrings
    ;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    entry_paths
    file_source
    implementation_values
    instance
    program_names
    shell_work
    ;
  key = "files.manager.adapters.yazi";
  manager.files.manager.adapter = [ "yazi" ];
  stated =
    {
      applications ? { },
      flavor ? { },
    }:
    instance {
      applications = manager // applications;
      inherit flavor key;
    };
  default_assembly = stated { };
  role_applications = {
    media.player = {
      default_player = "mpv";
      adapter = [ "mpv" ];
    };
    images.viewer = {
      default_viewer = "swayimg";
      adapter = [ "swayimg" ];
    };
    terminal = {
      default_terminal = "kitty";
      adapter = [ "kitty" ];
    };
    text.viewer = {
      default_viewer = "bat";
      adapter = [ "bat" ];
    };
  };
  roles = stated { applications = role_applications; };
  themed = stated { flavor.appearance.theme.adapter = "catppuccin"; };
  exception = {
    files.manager = {
      adapter = [ "yazi" ];
      appearance.theme.palette.accent = "#102030";
    };
  };
  excepted = stated {
    applications = exception;
    flavor.appearance.theme.adapter = "catppuccin";
  };
  unthemed_exception = stated { applications = exception; };
  foreign_text = name: readFile (../foreign_code + "/${name}");
  text_source = name: text: "${writeText name text}";
  role_fragment =
    name: placeholder: command:
    replaceStrings [ placeholder ] [ command ] (foreign_text name);
  configuration_source =
    assembly: file_source ".config/yazi/yazi.toml" assembly.contributions;
  text_presence = pattern: text: match ".*${pattern}.*" text != null;
  plain_text = foreign_text "yazi.toml";
  wrapper_text = foreign_text "termfilechooser_wrapper.sh";
  wrapper_pattern = ''sh -c "[$]termcmd \\"\\[$]@\\"" termfilechooser "[$]cmd" "[$]@"'';
  role_text =
    plain_text
    + role_fragment "video_opener.toml" "@player@" "mpv"
    + role_fragment "image_opener.toml" "@viewer@" "swayimg"
    + role_fragment "table_previewer.toml" "@highlighter@" "bat --color=always";
  file_chooser_path = ".config/xdg-desktop-portal-termfilechooser/config";
  theme_path = ".config/yazi/theme.toml";
  catppuccin =
    cymenixos.tree.nodes."flavors/appearance/theme".adapters.catppuccin;
  catppuccin_settings = filling {
    type = catppuccin.settings;
    value = { };
  };
  catppuccin_palette =
    (catppuccin.implementation { settings = catppuccin_settings; })
    .interface.palette;
  theme_text = palette: palette_text palette (foreign_text "palette.toml");
  hovered_colors =
    palette:
    match ".*\nhovered += [{] fg = \"([^\"]*)\", bg = \"([^\"]*)\" [}]\n.*" (
      theme_text palette
    );
  theme_source = assembly: file_source theme_path assembly.contributions;
  exception_palette = catppuccin_palette // {
    accent = "#102030";
  };
  plain_files = entry_paths "files" default_assembly.contributions;
  role_files = entry_paths "files" roles.contributions;
  yazi = cymenixos.tree.nodes."flavors/applications/files/manager".adapters.yazi;
  yazi_settings = filling {
    type = yazi.settings;
    value = { };
  };
  manager_node = filling {
    type = yazi.port.settings;
    value = { };
  };
  absent_roles = {
    theme = null;
    players = { };
    viewers = { };
    highlighters = { };
    terminals = { };
    prompt = null;
    clients = { };
    directories = null;
  };
  person = yazi.implementation {
    node = manager_node;
    settings = yazi_settings;
    entries.adapter = "yazi";
    dependencies = absent_roles // {
      prompt.rendering = {
        program = "starship";
        arguments = [
          {
            variant = "text";
            text = "prompt";
          }
        ];
      };
      clients.gitui = {
        application.command = "gitui";
        default = true;
      };
    };
  };
  person_contributions = implementation_values person;
  plain_keymap_text = foreign_text "keymap.toml";
  client_keymap_text =
    plain_keymap_text + role_fragment "client_binding.toml" "@client@" "gitui";
  plain_initialization_text = foreign_text "init.lua";
  prompt_initialization_text =
    plain_initialization_text + foreign_text "prompt_setup.lua";
  keymap_path = ".config/yazi/keymap.toml";
  initialization_path = ".config/yazi/init.lua";
  client_path = ".config/yazi/plugins/version-control.yazi/main.lua";
  prompt_path = ".config/yazi/plugins/prompt.yazi/main.lua";
  person_files = entry_paths "files" person_contributions;
  plugin_source =
    plugin: upstream_call: call:
    "${substitute {
      src = "${plugin}/main.lua";
      substitutions = [
        "--replace-fail"
        upstream_call
        call
      ];
    }}";
  client_source =
    command: plugin_source yaziPlugins.lazygit "\"lazygit\"," command;
  prompt_source =
    program:
    plugin_source yaziPlugins.starship
      "Command(\"starship\")\n                :arg(\"prompt\")"
      "Command(\"${program}\"):arg(\"prompt\")";
  versioned = stated {
    applications.development.version_control = {
      adapter = "git";
      clients = {
        adapter = [ "lazygit" ];
        default_client = "lazygit";
      };
    };
  };
  prompted = stated {
    flavor.session.shell = {
      adapter = "zsh";
      prompt.adapter = "starship";
    };
  };
  directory_assembly = stated {
    applications.files = {
      manager.adapter = [ "yazi" ];
      directories.adapter = "xdg_user_dirs";
    };
  };
  shortcut_aliases = contributions: (shell_work contributions).aliases;
  shortcut_node = filling {
    type = yazi.port.settings;
    value.shortcuts = {
      D = "downloads";
      G = "games";
    };
  };
  shortcut_person = yazi.implementation {
    node = shortcut_node;
    settings = yazi_settings;
    entries.adapter = "yazi";
    dependencies = absent_roles // {
      directories.paths.downloads = "Downloads";
    };
  };
  default_person = yazi.implementation {
    node = manager_node;
    settings = yazi_settings;
    entries.adapter = "yazi";
    dependencies = absent_roles // {
      directories.paths.downloads = "Downloads";
    };
  };
  renamed_node = filling {
    type = yazi.port.settings;
    value.shortcuts.ne = "games";
  };
  renamed_person = yazi.implementation {
    node = renamed_node;
    settings = yazi_settings;
    entries.adapter = "yazi";
    dependencies = absent_roles // {
      directories.paths.downloads = "Downloads";
    };
  };
  machine_person = yazi.implementation {
    node = manager_node;
    settings = yazi_settings;
    entries.adapter = "yazi";
    dependencies = absent_roles // {
      directories.paths.machine_configuration = ".local/src/machine";
    };
  };
  shell_initialization =
    (shell_work default_assembly.contributions).initialization.body.zsh;
  client_interface = command: {
    application.command = command;
    default = false;
  };
  unnamed = yazi.implementation {
    node = manager_node;
    settings = yazi_settings;
    entries.adapter = "yazi";
    dependencies = absent_roles // {
      clients = {
        lazygit = client_interface "lazygit";
        gitui = client_interface "gitui";
      };
    };
  };
in
[
  {
    name = "a machine with the manager of files yazi assembles";
    outcome = default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "yazi states its interface";
    outcome = default_assembly.interface;
    expectation.default = false;
    expectation.application = {
      command = "y";
      desktop_entry = "yazi.desktop";
      media_types = [ ];
    };
  }
  {
    name = "yazi places its files in the home";
    outcome = plain_files;
    expectation = [
      ".config/yazi/yazi.toml"
      ".config/yazi/keymap.toml"
      ".config/yazi/init.lua"
      ".config/yazi/plugins/full-border.yazi"
      ".config/yazi/plugins/git.yazi"
      ".config/yazi/plugins/mediainfo.yazi"
      ".config/yazi/plugins/piper.yazi"
      ".config/yazi/plugins/rsync.yazi"
      ".config/yazi/plugins/smart-enter.yazi"
      ".config/yazi/plugins/toggle-pane.yazi"
    ];
  }
  {
    name = "yazi installs its programs";
    outcome = program_names default_assembly.contributions;
    expectation = [
      "yazi"
      "y"
      "file"
      "ffmpegthumbnailer"
      "unar"
      "poppler-glib"
      "jq"
      "fd"
      "ripgrep"
      "fzf"
      "zoxide"
      "wl-clipboard"
      "Image-ExifTool"
      "mediainfo"
      "glow"
      "hexyl"
      "eza"
      "rsync"
    ];
  }
  {
    name = "yazi gives every zsh of the person the function y";
    outcome = attrNames (shell_work default_assembly.contributions)
      .initialization.body;
    expectation = [ "zsh" ];
  }
  {
    name = "control and o open yazi in every zsh of the person";
    outcome = text_presence "\nbindkey -s '\\^o' 'y\\\\n'\n" shell_initialization;
    expectation = true;
  }
  {
    name = "the shortcuts of the manager open the directories of the person in yazi";
    outcome = {
      inherit (directory_assembly) errors;
      aliases = shortcut_aliases directory_assembly.contributions;
    };
    expectation = {
      errors = [ ];
      aliases = {
        D = "y \"$HOME/Downloads\"";
        I = "y \"$HOME/Pictures\"";
        M = "y \"$HOME/Music\"";
        S = "y \"$HOME/Pictures/screenshots\"";
        V = "y \"$HOME/Videos\"";
        docs = "y \"$HOME/Documents\"";
        isos = "y \"$HOME/Public/isos\"";
        notes = "y \"$HOME/Documents/notes\"";
        rr = "y \"$HOME/.local/src\"";
      };
    };
  }
  {
    name = "a person without directories has no shortcut and no error";
    outcome = {
      inherit (default_assembly) errors;
      aliases = shortcut_aliases default_assembly.contributions;
    };
    expectation = {
      errors = [ ];
      aliases = { };
    };
  }
  {
    name = "a shortcut that names no directory of the person is an error at its key";
    outcome = {
      errors = map cymenixos.error.description shortcut_person.errors;
      aliases = shortcut_aliases (implementation_values shortcut_person);
    };
    expectation = {
      errors = [
        "shortcuts.G: expected the name of a directory of the person, found games"
      ];
      aliases.D = "y \"$HOME/Downloads\"";
    };
  }
  {
    name = "a default shortcut whose directory the person lacks is left out without an error";
    outcome = {
      errors = map cymenixos.error.description default_person.errors;
      aliases = shortcut_aliases (implementation_values default_person);
    };
    expectation = {
      errors = [ ];
      aliases.D = "y \"$HOME/Downloads\"";
    };
  }
  {
    name = "a stated shortcut of a default name that names no directory is an error";
    outcome = map cymenixos.error.description renamed_person.errors;
    expectation = [
      "shortcuts.ne: expected the name of a directory of the person, found games"
    ];
  }
  {
    name = "the shortcut ne opens the configuration of the machine of the person";
    outcome = shortcut_aliases (implementation_values machine_person);
    expectation.ne = "y \"$HOME/.local/src/machine\"";
  }
  {
    name = "a person without a player or a viewer opens no video and no image";
    outcome = {
      source = configuration_source default_assembly;
      video = text_presence "video/\\*" plain_text;
      image = text_presence "image/\\*\"\nuse" plain_text;
    };
    expectation = {
      source = text_source "yazi.toml" plain_text;
      video = false;
      image = false;
    };
  }
  {
    name = "a person without a text viewer previews no table through it";
    outcome = {
      source = configuration_source default_assembly;
      table = text_presence "\\*\\.csv" plain_text;
    };
    expectation = {
      source = text_source "yazi.toml" plain_text;
      table = false;
    };
  }
  {
    name = "the player and the viewer of the person open videos and images";
    outcome = {
      source = configuration_source roles;
      player = text_presence "run = \"mpv %s\"" role_text;
      viewer = text_presence "run = \"swayimg %s\"" role_text;
    };
    expectation = {
      source = text_source "yazi.toml" role_text;
      player = true;
      viewer = true;
    };
  }
  {
    name = "the text viewer of the person previews a table";
    outcome = {
      source = configuration_source roles;
      table = text_presence "piper -- bat --color=always \"\\$1\"" role_text;
    };
    expectation = {
      source = text_source "yazi.toml" role_text;
      table = true;
    };
  }
  {
    name = "only a person with a terminal has the file chooser of yazi";
    outcome = {
      default_assembly = elem file_chooser_path plain_files;
      terminal = elem file_chooser_path role_files;
      portal = elem "xdg-desktop-portal-termfilechooser" (
        program_names roles.contributions
      );
    };
    expectation = {
      default_assembly = false;
      terminal = true;
      portal = true;
    };
  }
  {
    name = "the file chooser hands yazi its arguments without a text of a shell";
    outcome = {
      arguments = text_presence wrapper_pattern wrapper_text;
      shell_text = text_presence "command=\"[$]command" wrapper_text;
    };
    expectation = {
      arguments = true;
      shell_text = false;
    };
  }
  {
    name = "the palette of the theme colors the hovered entry of yazi";
    outcome = {
      source = theme_source themed;
      colors = hovered_colors catppuccin_palette;
    };
    expectation = {
      source = text_source "theme.toml" (theme_text catppuccin_palette);
      colors = [
        "#24273a"
        "#8aadf4"
      ];
    };
  }
  {
    name = "a person without a prompt or a client has neither plugin";
    outcome = {
      client = elem client_path plain_files;
      prompt = elem prompt_path plain_files;
      keymap = file_source keymap_path default_assembly.contributions;
      binding = text_presence "\"g\", \"i\"" plain_keymap_text;
      initialization = file_source initialization_path default_assembly.contributions;
      setup = text_presence "prompt" plain_initialization_text;
    };
    expectation = {
      client = false;
      prompt = false;
      keymap = text_source "keymap.toml" plain_keymap_text;
      binding = false;
      initialization = text_source "init.lua" plain_initialization_text;
      setup = false;
    };
  }
  {
    name = "g i runs the client of version control of the person";
    outcome = {
      call = file_source client_path person_contributions;
      keymap = file_source keymap_path person_contributions;
      binding = text_presence "desc = \"run gitui\"" client_keymap_text;
    };
    expectation = {
      call = client_source "\"gitui\",";
      keymap = text_source "keymap.toml" client_keymap_text;
      binding = true;
    };
  }
  {
    name = "the header shows the prompt of the person";
    outcome = {
      call = file_source prompt_path person_contributions;
      initialization = file_source initialization_path person_contributions;
      setup = text_presence "require\\(\"prompt\"\\):setup\\(\\)" prompt_initialization_text;
      license = elem ".config/yazi/plugins/prompt.yazi/LICENSE" person_files;
    };
    expectation = {
      call = prompt_source "starship";
      initialization = text_source "init.lua" prompt_initialization_text;
      setup = true;
      license = true;
    };
  }
  {
    name = "g i runs the default client of version control of the person";
    outcome = {
      inherit (versioned) errors;
      call = file_source client_path versioned.contributions;
    };
    expectation = {
      errors = [ ];
      call = client_source "\"${getExe lazygit}\",";
    };
  }
  {
    name = "a person who names no default client has no binding of a client";
    outcome = elem client_path (
      entry_paths "files" (implementation_values unnamed)
    );
    expectation = false;
  }
  {
    name = "the header shows the prompt that the prompt of the person prints";
    outcome = {
      inherit (prompted) errors;
      call = file_source prompt_path prompted.contributions;
    };
    expectation = {
      errors = [ ];
      call = prompt_source (getExe starship);
    };
  }
  {
    name = "an exception of the palette at the manager wins over the theme";
    outcome = {
      inherit (excepted) errors;
      source = theme_source excepted;
      colors = hovered_colors exception_palette;
    };
    expectation = {
      errors = [ ];
      source = text_source "theme.toml" (theme_text exception_palette);
      colors = [
        "#24273a"
        "#102030"
      ];
    };
  }
  {
    name = "an exception without a theme of the person is an error of its concern";
    outcome = map (stated_error: stated_error.variant) unthemed_exception.errors;
    expectation = [
      "concern_absence"
      "concern_absence"
    ];
  }
]
