{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling;
  inherit (cymenixos.appearance) palette_text;
  inherit (cymenixos.packages)
    substitute
    writeText
    yaziPlugins
    ;
  inherit (builtins)
    elem
    head
    match
    readFile
    replaceStrings
    ;
  inherit (fixture)
    entry_paths
    file_source
    instance
    program_names
    shell_work
    shell_languages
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
  exception = {
    files.manager = {
      adapter = [ "yazi" ];
      appearance.theme.palette.accent = "#102030";
    };
  };
  unthemed_exception = stated { applications = exception; };
  tool = command: {
    application = {
      inherit command;
      media_types = [ ];
    };
    default_selection = true;
  };
  role_dependencies = {
    players.fixture = tool "fixture-player";
    viewers.fixture = tool "fixture-image-viewer";
    highlighters.fixture = tool "fixture-highlighter";
    terminals.fixture = tool "fixture-terminal";
  };
  terminal_colors = {
    black = "#000001";
    red = "#000002";
    green = "#000003";
    yellow = "#000004";
    blue = "#000005";
    magenta = "#000006";
    cyan = "#000007";
    white = "#000008";
  };
  window_colors = {
    focus = "#000009";
    rest = "#00000a";
  };
  fixture_palette = {
    background = "#000010";
    foreground = "#000011";
    accent = "#000012";
    selection = "#000013";
    surface = "#000014";
    border = "#000015";
    shadow = "#000016";
    subtext = "#000017";
    highlight = "#000018";
    overlay = "#000019";
    states = {
      error = "#000020";
      success = "#000021";
      warning = "#000022";
    };
    terminal = {
      regular_colors = terminal_colors;
      bright_colors = terminal_colors;
      borders = window_colors;
      tabs = window_colors;
      marks = [ ];
    };
  };
  fixture_theme = {
    mode = "dark_mode";
    palette = fixture_palette;
  };
  foreign_text = name: readFile (../foreign_code + "/${name}");
  text_source = name: text: "${writeText name text}";
  role_fragment =
    name: placeholder: command:
    replaceStrings [ placeholder ] [ command ] (foreign_text name);
  configuration_source =
    assembly: file_source ".config/yazi/yazi.toml" assembly.realization.home;
  text_presence = pattern: text: match ".*${pattern}.*" text != null;
  setting_text = ''
    [mgr]
    show_hidden = false
    show_symlink = true

    [preview]
    image_delay = 30
    max_height = 900
    max_width = 600

  '';
  plain_text =
    setting_text
    + replaceStrings [ "@glow_style@" ] [ "auto" ] (foreign_text "yazi.toml");
  wrapper_text = foreign_text "termfilechooser_wrapper.sh";
  wrapper_pattern = ''sh -c "[$]termcmd \\"\\[$]@\\"" termfilechooser "[$]cmd" "[$]@"'';
  role_text =
    plain_text
    + role_fragment "video_opener.toml" "@player@" "fixture-player"
    + role_fragment "image_opener.toml" "@viewer@" "fixture-image-viewer"
    + role_fragment "table_previewer.toml" "@highlighter@" "fixture-highlighter";
  file_chooser_path = ".config/xdg-desktop-portal-termfilechooser/config";
  backend_name = backend: backend.name;
  backend_names =
    portals: map backend_name (cymenixos.linux.field_values [ "backends" ] portals);
  theme_path = ".config/yazi/theme.toml";
  theme_text = palette: palette_text palette (foreign_text "palette.toml");
  hovered_colors =
    palette:
    match ".*\nhovered += [{] fg = \"([^\"]*)\", bg = \"([^\"]*)\" [}]\n.*" (
      theme_text palette
    );
  theme_source = homes: file_source theme_path homes;
  exception_palette = fixture_palette // {
    accent = "#102030";
  };
  plain_files = entry_paths "files" default_assembly.realization.home;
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
    editors = { };
    document_viewers = { };
    desktop = null;
    prompt = null;
    clients = { };
    directories = null;
    selectors = { };
    navigators = { };
    searchers = { };
  };
  tool_dependencies = {
    selectors.fzf.program = "/nix/store/fixture-fzf/bin/fzf";
    navigators.zoxide.program = "/nix/store/fixture-zoxide/bin/zoxide";
    searchers.ripgrep.program = "/nix/store/fixture-ripgrep/bin/rg";
  };
  tool_homes = implementation_homes {
    dependencies = tool_dependencies;
  };
  toolless_homes = implementation_homes { };
  first_program = homes: head (cymenixos.linux.field_values [ "programs" ] homes);
  implementation_outcome =
    {
      node_value ? { },
      settings_value ? { },
      dependencies ? { },
    }:
    yazi.implementation {
      node = filling {
        type = yazi.port.settings;
        value = node_value;
      };
      settings = filling {
        type = yazi.settings;
        value = settings_value;
      };
      entries.adapter = "yazi";
      dependencies = absent_roles // dependencies;
    };
  implementation_homes =
    arguments: (implementation_outcome arguments).interface.realization.home;
  role_outcome = implementation_outcome { dependencies = role_dependencies; };
  roles = role_outcome.interface.realization.home;
  role_portals = role_outcome.interface.realization.portals;
  role_files = entry_paths "files" roles;
  role_source = file_source ".config/yazi/yazi.toml" roles;
  themed = implementation_homes { dependencies.theme = fixture_theme; };
  excepted_outcome = implementation_outcome {
    node_value.appearance.theme.palette.accent = "#102030";
    dependencies.theme = fixture_theme;
  };
  excepted_home = excepted_outcome.interface.realization.home;
  editor_interface = surface: {
    application.command = "fixture-editor";
    inherit surface;
    default_selection = true;
  };
  editor_source =
    surface:
    file_source ".config/yazi/yazi.toml" (implementation_homes {
      dependencies.editors.fixture = editor_interface surface;
    });
  editor_text =
    surface_line:
    plain_text
    + replaceStrings [ "@editor@" "@surface@" ] [ "fixture-editor" surface_line ] (
      foreign_text "editor_opener.toml"
    );
  document_viewer = {
    application = {
      command = "fixture-document-viewer";
      media_types = [
        "application/pdf"
        "application/epub+zip"
      ];
    };
    default_selection = true;
  };
  document_source = file_source ".config/yazi/yazi.toml" (implementation_homes {
    dependencies.document_viewers.fixture = document_viewer;
  });
  document_text =
    plain_text
    + ''

      [[open.prepend_rules]]
      mime = "application/pdf"
      use = "document"

      [[open.prepend_rules]]
      mime = "application/epub+zip"
      use = "document"
    ''
    + role_fragment "document_opener.toml" "@viewer@" "fixture-document-viewer";
  desktop_programs =
    display_protocol:
    elem "wl-clipboard" (
      program_names (implementation_homes {
        dependencies.desktop.display_protocol = display_protocol;
      })
    );
  status_source = homes: file_source initialization_path homes;
  status_text =
    color:
    replaceStrings [ "@regular_magenta@" ] [ color ] (foreign_text "init.lua");
  account_dependencies = {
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
      default_selection = true;
    };
  };
  account = yazi.implementation {
    node = manager_node;
    settings = yazi_settings;
    entries.adapter = "yazi";
    dependencies = absent_roles // account_dependencies;
  };
  account_homes = account.interface.realization.home;
  plain_keymap_text = ''
    [[mgr.prepend_keymap]]
    on = ["Z"]
    run = ["noop"]

    [[mgr.prepend_keymap]]
    on = ["S"]
    run = ["noop"]

    [[mgr.prepend_keymap]]
    on = ["z"]
    run = ["noop"]

  '';
  client_keymap_text =
    plain_keymap_text + role_fragment "client_binding.toml" "@client@" "gitui";
  plain_initialization_text = status_text "magenta";
  prompt_initialization_text =
    plain_initialization_text + foreign_text "prompt_setup.lua";
  keymap_path = ".config/yazi/keymap.toml";
  initialization_path = ".config/yazi/init.lua";
  client_path = ".config/yazi/plugins/version-control.yazi/main.lua";
  prompt_path = ".config/yazi/plugins/prompt.yazi/main.lua";
  account_files = entry_paths "files" account_homes;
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
  directory_assembly = stated {
    applications.files = {
      manager = {
        adapter = [ "yazi" ];
        shortcuts = {
          D = "downloads";
          I = "pictures";
          S = "screenshots";
          rr = "sources";
        };
      };
      directories.adapter = "xdg_user_dirs";
    };
  };
  declared_outcome = implementation_outcome {
    node_value = {
      listing = {
        hidden_files = true;
        link_targets = false;
      };
      deletion = "erasure";
      shell.binding = "^o";
    };
    settings_value = {
      bindings = [
        {
          keys = [ "n" ];
          commands = [ "plugin toggle-pane max-preview" ];
          description = "Maximize or restore the preview pane";
        }
      ];
      preview.image = {
        delay.milliseconds = 0;
        size = {
          width = 1000;
          height = 1000;
        };
      };
    };
    dependencies.theme = fixture_theme;
  };
  declared_home = declared_outcome.interface.realization.home;
  declared_initialization =
    (shell_work declared_outcome.interface.realization.shell)
    .initialization.body.z_shell;
  shortcut_aliases = stated_interface: stated_interface.aliases;
  shortcut_node = filling {
    type = yazi.port.settings;
    value.shortcuts = {
      D = "downloads";
      G = "games";
    };
  };
  shortcut_account = yazi.implementation {
    node = shortcut_node;
    settings = yazi_settings;
    entries.adapter = "yazi";
    dependencies = absent_roles // {
      directories.paths.downloads = "Downloads";
    };
  };
  machine_node = filling {
    type = yazi.port.settings;
    value.shortcuts.ne = "machine_configuration";
  };
  machine_account = yazi.implementation {
    node = machine_node;
    settings = yazi_settings;
    entries.adapter = "yazi";
    dependencies = absent_roles // {
      directories.paths.machine_configuration = ".local/src/machine";
    };
  };
  declined_outcome = implementation_outcome {
    settings_value = {
      openers = {
        editor = false;
        documents = false;
        videos = false;
        images = false;
      };
      preview.table = false;
      plugins = {
        version_control = false;
        prompt = false;
      };
      file_chooser = false;
    };
    dependencies = role_dependencies // {
      editors.fixture = editor_interface "terminal";
      document_viewers.fixture = document_viewer;
      inherit (account_dependencies) prompt clients;
    };
  };
  declined_assembly = {
    inherit (declined_outcome) errors;
    realization.home = declined_outcome.interface.realization.home;
  };
  declined_files = entry_paths "files" declined_assembly.realization.home;
  roleless_files = entry_paths "files" (implementation_homes { });
  shell_initialization =
    (shell_work default_assembly.realization.shell).initialization.body.z_shell;
  client_interface = command: {
    application.command = command;
    default_selection = false;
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
    expectation = {
      default_selection = false;
      aliases = { };
      application = {
        command = "y";
        media_types = [ "inode/directory" ];
      };
    };
  }
  {
    name = "yazi offers Linux its desktop entry";
    outcome = default_assembly.realization.applications;
    expectation = [
      {
        command = "y";
        desktop_entry = "yazi.desktop";
        window_class = null;
      }
    ];
  }
  {
    name = "yazi writes its files in the home";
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
    outcome = program_names default_assembly.realization.home;
    expectation = [
      "yazi"
      "y"
      "file"
      "ffmpegthumbnailer"
      "unar"
      "poppler-glib"
      "jq"
      "fd"
      "Image-ExifTool"
      "mediainfo"
      "glow"
      "hexyl"
      "eza"
      "rsync"
      "wl-clipboard"
    ];
  }
  {
    name = "yazi gives every zsh of the account the function y";
    outcome = shell_languages (shell_work default_assembly.realization.shell)
      .initialization.body;
    expectation = [ "z_shell" ];
  }
  {
    name = "no key of the shell opens yazi by default";
    outcome = text_presence "bindkey" shell_initialization;
    expectation = false;
  }
  {
    name = "a declared key of the shell opens yazi in every zsh of the account";
    outcome = text_presence "\nbindkey -s '\\^o' 'y\\\\n'\n" declared_initialization;
    expectation = true;
  }
  {
    name = "a declared listing, preview and glow style reach the configuration of yazi";
    outcome = {
      inherit (declared_outcome) errors;
      source = file_source ".config/yazi/yazi.toml" declared_home;
      default = text_presence "-s=auto" plain_text;
    };
    expectation = {
      errors = [ ];
      source = text_source "yazi.toml" (
        replaceStrings
          [
            "show_hidden = false"
            "show_symlink = true"
            "image_delay = 30"
            "max_height = 900"
            "max_width = 600"
            "-s=auto"
          ]
          [
            "show_hidden = true"
            "show_symlink = false"
            "image_delay = 0"
            "max_height = 1000"
            "max_width = 1000"
            "-s=dark"
          ]
          plain_text
      );
      default = true;
    };
  }
  {
    name = "declared bindings and an erasure reach the keymap of yazi";
    outcome = file_source keymap_path declared_home;
    expectation = text_source "keymap.toml" (
      ''
        [[mgr.prepend_keymap]]
        desc = "Maximize or restore the preview pane"
        on = ["n"]
        run = ["plugin toggle-pane max-preview"]

        [[mgr.prepend_keymap]]
        desc = "Remove files instantly"
        on = ["d"]
        run = ["shell --confirm 'rm -rf %s'"]

      ''
      + plain_keymap_text
    );
  }
  {
    name = "yazi unbinds the plugins and the search whose tools the account lacks";
    outcome = file_source keymap_path default_assembly.realization.home;
    expectation = text_source "keymap.toml" plain_keymap_text;
  }
  {
    name = "yazi retains the plugins and the search whose tools the account has";
    outcome = file_source keymap_path tool_homes;
    expectation = text_source "keymap.toml" "";
  }
  {
    name = "yazi runs the programs of the tools of the account from its own path";
    outcome = {
      tools = first_program tool_homes == first_program toolless_homes;
      programs = program_names tool_homes == program_names toolless_homes;
    };
    expectation = {
      tools = false;
      programs = true;
    };
  }
  {
    name = "the shortcuts of the manager open the directories of the account in yazi";
    outcome = {
      inherit (directory_assembly) errors;
      aliases = shortcut_aliases directory_assembly.interface;
    };
    expectation = {
      errors = [ ];
      aliases = {
        D = "y \"$HOME/Downloads\"";
        I = "y \"$HOME/Pictures\"";
        S = "y \"$HOME/Pictures/screenshots\"";
        rr = "y \"$HOME/.local/src\"";
      };
    };
  }
  {
    name = "an account without directories has no shortcut and no error";
    outcome = {
      inherit (default_assembly) errors;
      aliases = shortcut_aliases default_assembly.interface;
    };
    expectation = {
      errors = [ ];
      aliases = { };
    };
  }
  {
    name = "a shortcut that names no directory of the account is an error at its key";
    outcome = {
      errors = map cymenixos.error.description shortcut_account.errors;
      aliases = shortcut_aliases shortcut_account.interface;
    };
    expectation = {
      errors = [
        "shortcuts.G: expected the name of a directory of the account, found games"
      ];
      aliases.D = "y \"$HOME/Downloads\"";
    };
  }
  {
    name = "a shortcut opens a directory another role offers to the account";
    outcome = shortcut_aliases machine_account.interface;
    expectation.ne = "y \"$HOME/.local/src/machine\"";
  }
  {
    name = "an account without a player or a viewer opens no video and no image";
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
    name = "an account without a text viewer previews no table through it";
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
    name = "the player and the viewer of the account open videos and images";
    outcome = {
      source = role_source;
      player = text_presence "run = \"fixture-player %s\"" role_text;
      viewer = text_presence "run = \"fixture-image-viewer %s\"" role_text;
    };
    expectation = {
      source = text_source "yazi.toml" role_text;
      player = true;
      viewer = true;
    };
  }
  {
    name = "the text viewer of the account previews a table";
    outcome = {
      source = role_source;
      table = text_presence "piper -- fixture-highlighter \"\\$1\"" role_text;
    };
    expectation = {
      source = text_source "yazi.toml" role_text;
      table = true;
    };
  }
  {
    name = "only an account with a terminal has the file chooser of yazi";
    outcome = {
      default_assembly = elem file_chooser_path plain_files;
      terminal = elem file_chooser_path role_files;
      portal = backend_names role_portals;
    };
    expectation = {
      default_assembly = false;
      terminal = true;
      portal = [ "termfilechooser" ];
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
      colors = hovered_colors fixture_palette;
    };
    expectation = {
      source = text_source "theme.toml" (theme_text fixture_palette);
      colors = [
        "#000010"
        "#000012"
      ];
    };
  }
  {
    name = "the status line shows the owner in the magenta of the terminal palette of the theme";
    outcome = {
      themed = status_source themed;
      excepted_home = status_source (implementation_homes {
        node_value.appearance.theme.palette.terminal.regular_colors.magenta = "#abcdef";
        dependencies.theme = fixture_theme;
      });
      plain_value = status_source default_assembly.realization.home;
      placeholder = text_presence "@regular_magenta@" plain_initialization_text;
    };
    expectation = {
      themed = text_source "init.lua" (status_text "#000006");
      excepted_home = text_source "init.lua" (status_text "#abcdef");
      plain_value = text_source "init.lua" (status_text "magenta");
      placeholder = false;
    };
  }
  {
    name = "the default editor of the account edits every file, blocking in a terminal";
    outcome = {
      terminal = editor_source "terminal";
      window = editor_source "window";
      plain_value = text_presence "opener[.]edit" plain_text;
    };
    expectation = {
      terminal = text_source "yazi.toml" (editor_text "block = true");
      window = text_source "yazi.toml" (editor_text "orphan = true");
      plain_value = false;
    };
  }
  {
    name = "an absence of an opener leaves the editor and the documents to yazi";
    outcome = file_source ".config/yazi/yazi.toml" (implementation_homes {
      settings_value.openers = {
        editor = false;
        documents = false;
      };
      dependencies = {
        editors.fixture = editor_interface "terminal";
        document_viewers.fixture = document_viewer;
      };
    });
    expectation = text_source "yazi.toml" plain_text;
  }
  {
    name = "an absence of every role leaves yazi as it is without the roles of the account";
    outcome = {
      configuration = configuration_source declined_assembly;
      keymap = file_source keymap_path declined_assembly.realization.home;
      initialization = file_source initialization_path declined_assembly.realization.home;
      inherit (declined_assembly) errors;
      files = declined_files;
      backends = backend_names declined_outcome.interface.realization.portals;
    };
    expectation = {
      configuration = text_source "yazi.toml" plain_text;
      keymap = text_source "keymap.toml" plain_keymap_text;
      initialization = text_source "init.lua" plain_initialization_text;
      errors = [ ];
      files = roleless_files;
      backends = [ ];
    };
  }
  {
    name = "the default viewer of documents opens every media type it names";
    outcome = {
      source = document_source;
      plain_value = text_presence "use = \"document\"" plain_text;
    };
    expectation = {
      source = text_source "yazi.toml" document_text;
      plain_value = false;
    };
  }
  {
    name = "the clipboard of Wayland is in the home only on a desktop of Wayland or none";
    outcome = {
      wayland = desktop_programs "wayland";
      x11 = desktop_programs "x11";
      plain_value = elem "wl-clipboard" (
        program_names default_assembly.realization.home
      );
    };
    expectation = {
      wayland = true;
      x11 = false;
      plain_value = true;
    };
  }
  {
    name = "an account without a prompt or a client has neither plugin";
    outcome = {
      client = elem client_path plain_files;
      prompt = elem prompt_path plain_files;
      keymap = file_source keymap_path default_assembly.realization.home;
      binding = text_presence "\"g\", \"i\"" plain_keymap_text;
      initialization = file_source initialization_path default_assembly.realization.home;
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
    name = "g i runs the client of version control of the account";
    outcome = {
      call = file_source client_path account_homes;
      keymap = file_source keymap_path account_homes;
      binding = text_presence "desc = \"run gitui\"" client_keymap_text;
    };
    expectation = {
      call = client_source "\"gitui\",";
      keymap = text_source "keymap.toml" client_keymap_text;
      binding = true;
    };
  }
  {
    name = "the header shows the prompt of the account";
    outcome = {
      call = file_source prompt_path account_homes;
      initialization = file_source initialization_path account_homes;
      setup = text_presence "require\\(\"prompt\"\\):setup\\(\\)" prompt_initialization_text;
      license = elem ".config/yazi/plugins/prompt.yazi/LICENSE" account_files;
    };
    expectation = {
      call = prompt_source "starship";
      initialization = text_source "init.lua" prompt_initialization_text;
      setup = true;
      license = true;
    };
  }
  {
    name = "an account that names no default client has no binding of a client";
    outcome = elem client_path (
      entry_paths "files" unnamed.interface.realization.home
    );
    expectation = false;
  }
  {
    name = "an exception of the palette at the manager wins over the theme";
    outcome = {
      inherit (excepted_outcome) errors;
      source = theme_source excepted_home;
      colors = hovered_colors exception_palette;
    };
    expectation = {
      errors = [ ];
      source = text_source "theme.toml" (theme_text exception_palette);
      colors = [
        "#000010"
        "#102030"
      ];
    };
  }
  {
    name = "an exception without a theme of the account is an error of its concern";
    outcome = map (stated_error: stated_error.variant) unthemed_exception.errors;
    expectation = [
      "concern_absence"
      "concern_absence"
    ];
  }
]
