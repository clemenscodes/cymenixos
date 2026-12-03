{ cymenixos, platform }:
let
  inherit (cymenixos) filling;
  inherit (builtins)
    attrNames
    elem
    match
    readFile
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
  key = "files.manager";
  manager.files.manager.adapter = "yazi";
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
  roles = stated {
    applications = {
      media.player.adapter = "mpv";
      images.viewer.adapter = "swayimg";
      terminal.adapter = "kitty";
      text.viewer.adapter = "bat";
    };
  };
  themed = stated { flavor.appearance.theme.adapter = "catppuccin"; };
  exception = {
    files.manager = {
      adapter = "yazi";
      appearance.theme.palette.accent = "#102030";
    };
  };
  excepted = stated {
    applications = exception;
    flavor.appearance.theme.adapter = "catppuccin";
  };
  unthemed_exception = stated { applications = exception; };
  configuration_text =
    assembly:
    readFile (file_source ".config/yazi/yazi.toml" assembly.contributions);
  text_presence = pattern: text: match ".*${pattern}.*" text != null;
  plain_text = configuration_text default_assembly;
  role_text = configuration_text roles;
  file_chooser_path = ".config/xdg-desktop-portal-termfilechooser/config";
  theme_path = ".config/yazi/theme.toml";
  hovered_colors =
    assembly:
    match ".*\nhovered += [{] fg = \"([^\"]*)\", bg = \"([^\"]*)\" [}]\n.*" (
      readFile (file_source theme_path assembly.contributions)
    );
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
    player = null;
    viewer = null;
    highlighter = null;
    terminal = null;
    prompt = null;
    clients = null;
    directories = null;
  };
  person = yazi.implementation {
    node = manager_node;
    settings = yazi_settings;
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
      clients = {
        settings.default_client = "gitui";
        interfaces.gitui.application.command = "gitui";
      };
    };
  };
  person_contributions = implementation_values person;
  home_text = path: contributions: readFile (file_source path contributions);
  keymap_path = ".config/yazi/keymap.toml";
  initialization_path = ".config/yazi/init.lua";
  client_path = ".config/yazi/plugins/version-control.yazi/main.lua";
  prompt_path = ".config/yazi/plugins/prompt.yazi/main.lua";
  prompt_argument = ":arg\\(\"prompt\"\\)";
  stub_prompt_call = "Command\\(\"starship\"\\)${prompt_argument}";
  starship_program = "/nix/store/.*/bin/starship";
  store_prompt_call = "Command\\(\"${starship_program}\"\\)${prompt_argument}";
  person_files = entry_paths "files" person_contributions;
  client_text = home_text client_path person_contributions;
  versioned = stated {
    applications.development.version_control = {
      adapter = "git";
      clients = {
        default_client = "daily_client";
        daily_client.adapter = "lazygit";
      };
    };
  };
  versioned_client_text = home_text client_path versioned.contributions;
  prompted = stated {
    flavor.session.shell = {
      adapter = "zsh";
      prompt.adapter = "starship";
    };
  };
  directory_assembly = stated {
    applications.files = {
      manager.adapter = "yazi";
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
    dependencies = absent_roles // {
      directories.paths.downloads = "Downloads";
    };
  };
  default_person = yazi.implementation {
    node = manager_node;
    settings = yazi_settings;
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
    dependencies = absent_roles // {
      directories.paths.downloads = "Downloads";
    };
  };
  machine_person = yazi.implementation {
    node = manager_node;
    settings = yazi_settings;
    dependencies = absent_roles // {
      directories.paths.machine_configuration = ".local/src/machine";
    };
  };
  shell_initialization =
    (shell_work default_assembly.contributions).initialization.body.zsh;
  unnamed = stated {
    applications.development.version_control = {
      adapter = "git";
      clients.daily_client.adapter = "lazygit";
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
      video = text_presence "video/\\*" plain_text;
      image = text_presence "image/\\*\"\nuse" plain_text;
    };
    expectation = {
      video = false;
      image = false;
    };
  }
  {
    name = "a person without a text viewer previews no table through it";
    outcome = text_presence "\\*\\.csv" plain_text;
    expectation = false;
  }
  {
    name = "the player and the viewer of the person open videos and images";
    outcome = {
      player = text_presence "run = \"mpv %s\"" role_text;
      viewer = text_presence "run = \"swayimg %s\"" role_text;
    };
    expectation = {
      player = true;
      viewer = true;
    };
  }
  {
    name = "the text viewer of the person previews a table";
    outcome = text_presence "piper -- bat --color=always \"\\$1\"" role_text;
    expectation = true;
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
    name = "the palette of the theme colors the hovered entry of yazi";
    outcome = hovered_colors themed;
    expectation = [
      "#24273a"
      "#8aadf4"
    ];
  }
  {
    name = "a person without a prompt or a client has neither plugin";
    outcome = {
      client = elem client_path plain_files;
      prompt = elem prompt_path plain_files;
      binding = text_presence "\"g\", \"i\"" (
        home_text keymap_path default_assembly.contributions
      );
      setup = text_presence "prompt" (
        home_text initialization_path default_assembly.contributions
      );
    };
    expectation = {
      client = false;
      prompt = false;
      binding = false;
      setup = false;
    };
  }
  {
    name = "g i runs the client of version control of the person";
    outcome = {
      call = text_presence "\"gitui\"," client_text;
      upstream = text_presence "lazygit" client_text;
      binding = text_presence "desc = \"run gitui\"" (
        home_text keymap_path person_contributions
      );
    };
    expectation = {
      call = true;
      upstream = false;
      binding = true;
    };
  }
  {
    name = "the header shows the prompt of the person";
    outcome = {
      call = text_presence stub_prompt_call (
        home_text prompt_path person_contributions
      );
      setup = text_presence "require\\(\"prompt\"\\):setup\\(\\)" (
        home_text initialization_path person_contributions
      );
      license = elem ".config/yazi/plugins/prompt.yazi/LICENSE" person_files;
    };
    expectation = {
      call = true;
      setup = true;
      license = true;
    };
  }
  {
    name = "g i runs the default client of version control of the person";
    outcome = {
      inherit (versioned) errors;
      call = text_presence "bin/lazygit\"," versioned_client_text;
    };
    expectation = {
      errors = [ ];
      call = true;
    };
  }
  {
    name = "a person who names no default client has no binding of a client";
    outcome = elem client_path (entry_paths "files" unnamed.contributions);
    expectation = false;
  }
  {
    name = "the header shows the prompt that the prompt of the person prints";
    outcome = {
      inherit (prompted) errors;
      call = text_presence store_prompt_call (
        home_text prompt_path prompted.contributions
      );
    };
    expectation = {
      errors = [ ];
      call = true;
    };
  }
  {
    name = "an exception of the palette at the manager wins over the theme";
    outcome = {
      inherit (excepted) errors;
      colors = hovered_colors excepted;
    };
    expectation = {
      errors = [ ];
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
