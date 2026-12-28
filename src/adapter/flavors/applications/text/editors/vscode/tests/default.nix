{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos)
    filling
    packages
    type
    ;
  inherit (builtins)
    baseNameOf
    fromJSON
    length
    head
    match
    readFile
    unsafeDiscardStringContext
    ;
  inherit (packages.lib) recursiveUpdate;
  view_order_text = readFile ../foreign_code/view_order.sh;
  view_order_presence = pattern: match pattern view_order_text != null;
  inherit (fixture)
    instance
    program_names
    entry_paths
    file_source
    session_variables
    ;
  editors_node = cymenixos.tree.nodes."flavors/applications/text/editors";
  adapter = editors_node.adapters.vscode;
  text_packages = packages // {
    writeText = _: text: text;
  };
  text_cymenixos = cymenixos // {
    packages = text_packages;
  };
  text_adapter = import ../. { cymenixos = text_cymenixos; };
  zed_adapter = import ../../zed { cymenixos = text_cymenixos; };
  editor = settings: {
    adapter = [ "vscode" ];
    default_editor = "vscode";
    adapters.vscode = recursiveUpdate {
      extensions.packages.marketplace = [ ];
    } settings;
  };
  key = "text.editors.adapters.vscode";
  editor_instance =
    settings:
    instance {
      applications.text.editors = editor settings;
      inherit key;
    };
  default_assembly = editor_instance { };
  inherit (default_assembly) interface;
  homes = default_assembly.realization.home;
  invocation_program_name = invocation: baseNameOf invocation.program;
  activation_program_names = map invocation_program_name (
    cymenixos.linux.field_values [ "activation" ] homes
  );
  persistence = cymenixos.linux.field_values [
    "persistence"
    "directories"
  ] homes;
  settings_source =
    settings:
    file_source ".config/Code/User/settings.json"
      (settings_outcome settings plain_node { }).interface.realization.home;
  bindings_source =
    settings:
    file_source ".config/Code/User/keybindings.json"
      (settings_outcome settings plain_node { }).interface.realization.home;
  behaviour_keys = [
    "editor.formatOnSave"
    "files.autoSave"
    "files.autoSaveDelay"
    "files.eol"
    "editor.minimap.enabled"
    "editor.scrollbar.horizontal"
    "editor.scrollbar.vertical"
    "terminal.integrated.scrollback"
    "terminal.integrated.persistentSessionScrollback"
    "terminal.integrated.copyOnSelection"
    "security.workspace.trust.banner"
    "security.workspace.trust.untrustedFiles"
  ];
  behaviour_value = document: key: document.${key} or null;
  behaviour_values =
    settings:
    let
      document = source_document (settings_source settings);
    in
    map (behaviour_value document) behaviour_keys;
  behaviour = {
    editing = {
      formatting.saving = true;
      saving = {
        trigger = "delay";
        delay.milliseconds = 300;
      };
      line_ending = "lf";
    };
    layout = {
      minimap = false;
      scroll_bars = false;
    };
    terminal = {
      scrollback = {
        lines = 50000;
        restoration.lines = 10000;
      };
      selection.copying_automation = true;
    };
    trust = {
      banner = null;
      untrusted_files = "opening";
    };
  };
  default_values = map (
    key:
    {
      "files.autoSave" = "off";
      "security.workspace.trust.banner" = "untilDismissed";
    }
    .${key} or null
  ) behaviour_keys;
  stated_bindings = [
    {
      key = "ctrl+e";
      command = "workbench.view.explorer";
    }
    {
      key = "ctrl+g";
      command = "vscode-neovim.send";
      condition = "editorTextFocus";
      arguments = "<C-/>";
    }
  ];
  shell_aliases = default_assembly.interface.aliases;
  filled_settings = filling {
    type = adapter.settings;
    value = { };
  };
  filled_extensions = filled_settings.extensions;
  extension = derivation {
    name = "extension";
    system = "x86_64-linux";
    builder = "/bin/sh";
    vscodeExtUniqueId = "publisher.extension";
    vscodeExtPublisher = "publisher";
    version = "1.0.0";
  };
  machine_links =
    cymenixos.linux.field_values [ "links" ]
      (editor_instance {
        extensions.packages.machine = [ extension ];
      }).realization.home;
  link_path = link: link.path;
  store_pattern = "/nix/store/[a-z0-9]+-extension";
  extension_path = "share/vscode/extensions/publisher.extension";
  target_pattern = "${store_pattern}/${extension_path}";
  store_target = link: match target_pattern link.target;
  binding = {
    key = "f";
    name = "Files";
    kind = "bindings";
  };
  direct_settings =
    settings:
    filling {
      type = adapter.settings;
      value = recursiveUpdate {
        extensions.packages.marketplace = [ ];
      } settings;
    };
  port_node =
    value:
    filling {
      type = adapter.port.settings;
      inherit value;
    };
  plain_node = port_node { };
  exception_node = port_node { appearance.fonts.monospace.size = 17; };
  settings_outcome =
    settings: node: dependencies:
    text_adapter.implementation {
      inherit node;
      settings = direct_settings settings;
      entries.adapter = "vscode";
      dependencies = {
        realizations.keyring = [ ];
        fonts.monospace = null;
        terminals = { };
        theme = null;
      }
      // dependencies;
    };
  direct_outcome = settings_outcome { };
  plain_outcome = direct_outcome plain_node { };
  keyring_outcome = direct_outcome plain_node {
    realizations.keyring = [
      {
        path = [ "keyring" ];
        entry_names = { };
        value.protocol = "secret_service";
      }
    ];
  };
  wayland_pattern =
    ".*--password-store=gnome-libsecret --ozone-platform-hint=auto "
    + "--enable-wayland-ime --enable-features=WaylandWindowDecorations.*";
  wayland_presence =
    outcome: match wayland_pattern (outcome_program outcome).preFixup != null;
  icon_outcome = settings_outcome { icon_theme = "vscode-icons"; } plain_node { };
  second_editor_variables =
    session_variables
      (instance {
        applications.text.editors = editor { } // {
          adapter = [
            "vscode"
            "neovim"
          ];
          default_editor = "neovim";
        };
        inherit key;
      }).realization.home;
  font = size: {
    family = "Lilex";
    inherit size;
    features = {
      ligatures = true;
      icons = false;
    };
  };
  plain_font.fonts.monospace = font 12 // {
    features = {
      ligatures = false;
      icons = false;
    };
  };
  plain_font_outcome = direct_outcome plain_node plain_font;
  ligature_summary = document: {
    editor = document."editor.fontLigatures" or null;
    terminal = document."terminal.integrated.fontLigatures.enabled" or null;
  };
  small_font.fonts.monospace = font 12;
  large_font.fonts.monospace = font 20;
  small_font_outcome = direct_outcome plain_node small_font;
  large_font_outcome = direct_outcome plain_node large_font;
  small_exception_outcome = direct_outcome exception_node small_font;
  large_exception_outcome = direct_outcome exception_node large_font;
  terminal_outcome = direct_outcome plain_node {
    terminals.kitty = {
      application.command = "kitty";
      default = true;
    };
  };
  undecided_terminal_outcome = direct_outcome plain_node {
    terminals = {
      kitty = {
        application.command = "kitty";
        default = false;
      };
      foot = {
        application.command = "foot";
        default = false;
      };
    };
  };
  palette = {
    background = "#24273a";
    foreground = "#cad3f5";
    accent = "#8aadf4";
    selection = "#363a4f";
    border = "#494d64";
    shadow = "#181926";
    subtext = "#b8c0e0";
    highlight = "#f4dbd6";
    states = {
      error = "#ed8796";
      success = "#a6da95";
      warning = "#eed49f";
    };
  };
  themed_settings =
    mode:
    outcome_settings (
      direct_outcome plain_node {
        theme = {
          name = "Catppuccin Macchiato";
          inherit mode palette;
        };
      }
    );
  dark_settings = themed_settings "dark_mode";
  declined_node = port_node {
    appearance = {
      theme = null;
      fonts.monospace = null;
    };
  };
  declined_settings = outcome_settings (
    direct_outcome declined_node (
      small_font
      // {
        theme = {
          name = "Catppuccin Macchiato";
          mode = "dark_mode";
          inherit palette;
        };
      }
    )
  );
  theme_summary = document: {
    theme = document."workbench.colorTheme" or null;
    background =
      document."workbench.colorCustomizations"."editor.background" or null;
    accent = document."workbench.colorCustomizations"."focusBorder" or null;
    error = document."workbench.colorCustomizations"."errorForeground" or null;
  };
  font_editors = {
    adapter = [
      "vscode"
      "zed"
    ];
    default_editor = "vscode";
    adapters.vscode.extensions.packages.marketplace = [ ];
    appearance.fonts.monospace.size = 17;
  };
  font_assembly = size: {
    applications.text.editors = font_editors;
    flavor.appearance.fonts.monospace = {
      adapter = "iosevka_nerd_font";
      inherit size;
    };
  };
  font_instance =
    size: entry:
    instance (font_assembly size // { key = "text.editors.adapters.${entry}"; });
  settings_paths = {
    vscode = ".config/Code/User/settings.json";
    zed = ".config/zed/settings.json";
  };
  font_settings_source =
    size: entry:
    let
      font_homes = (font_instance size entry).realization.home;
    in
    file_source settings_paths.${entry} font_homes;
  font_machine_errors = (font_instance 12 "vscode").errors;
  source_document = text: fromJSON (unsafeDiscardStringContext text);
  font_path = "preferences.alice.flavors.console.appearance.fonts";
  machine_fonts =
    size:
    let
      inherit ((fixture.machine (font_assembly size)).outcome) interfaces;
    in
    {
      monospace = interfaces."${font_path}.monospace";
      text = interfaces."${font_path}.text" or null;
    };
  machine_texts = size: {
    vscode =
      file_source settings_paths.vscode
        (direct_outcome exception_node { fonts = machine_fonts size; })
        .interface.realization.home;
    zed =
      file_source settings_paths.zed
        (zed_adapter.implementation {
          node = filling {
            type = editors_node.port.settings;
            value = {
              default_editor = "vscode";
              appearance.fonts.monospace.size = 17;
            };
          };
          settings = filling {
            type = zed_adapter.settings;
            value = { };
          };
          entries.adapter = "zed";
          dependencies = {
            fonts = machine_fonts size;
            theme = null;
            region = null;
            keyboard = null;
            selection = { };
            clients = { };
            assistants = { };
          };
        }).interface.realization.home;
  };
  machine_text =
    size: entry:
    let
      text = (machine_texts size).${entry};
      machine_source = font_settings_source size entry;
    in
    {
      inherit text;
      identity = machine_source == "${packages.writeText "settings.json" text}";
    };
  vscode_size =
    size: (source_document (machine_text size "vscode").text)."editor.fontSize";
  zed_size =
    size: (source_document (machine_text size "zed").text).buffer_font_size;
  machine_identity = size: entry: (machine_text size entry).identity;
  installed_package = head (cymenixos.linux.field_values [ "programs" ] homes);
  program = "${installed_package}/bin/code";
  argument_text = argument: argument.text;
  comparison_summary = part: {
    inherit (part) files;
    inherit (part.invocation) program;
    arguments = map argument_text part.invocation.arguments;
  };
  outcome_program =
    outcome:
    let
      values = outcome.interface.realization.home;
    in
    head (cymenixos.linux.field_values [ "programs" ] values);
  outcome_settings =
    outcome:
    let
      values = outcome.interface.realization.home;
    in
    source_document (file_source ".config/Code/User/settings.json" values);
  password_store =
    outcome:
    let
      store = match ".*--password-store=([a-z-]*).*" (outcome_program outcome)
      .preFixup;
    in
    if store == null then null else head store;
  outcome_size = outcome: (font_summary (outcome_settings outcome)).size;
  font_summary = document: {
    family = document."editor.fontFamily" or null;
    terminal_family = document."terminal.integrated.fontFamily" or null;
    size = document."editor.fontSize" or null;
  };
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a machine whose flavor names vscode assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "vscode writes its settings and its key bindings in the home";
    outcome = entry_paths "files" homes;
    expectation = [
      ".config/Code/User/settings.json"
      ".config/Code/User/keybindings.json"
    ];
  }
  {
    name =
      "vscode saves by hand, shows the banner of trust until its dismissal and leaves the"
      + " rest to VS Code by default";
    outcome = behaviour_values { };
    expectation = default_values;
  }
  {
    name = "the declared editing, layout, terminal and trust reach the settings of vscode";
    outcome = behaviour_values behaviour;
    expectation = [
      true
      "afterDelay"
      300
      "\n"
      false
      "hidden"
      "hidden"
      50000
      10000
      true
      "never"
      "open"
    ];
  }
  {
    name = "vscode binds no key of its own by default";
    outcome = fromJSON (bindings_source { });
    expectation = [ ];
  }
  {
    name = "the declared bindings are the key bindings of vscode";
    outcome = fromJSON (bindings_source {
      bindings = stated_bindings;
    });
    expectation = [
      {
        key = "ctrl+e";
        command = "workbench.view.explorer";
      }
      {
        key = "ctrl+g";
        command = "vscode-neovim.send";
        when = "editorTextFocus";
        args = "<C-/>";
      }
    ];
  }
  {
    name = "a binding of vscode names its command";
    outcome = settings_errors { bindings = [ { key = "ctrl+e"; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "vscode installs its program for its user";
    outcome = program_names homes;
    expectation = [ "vscode" ];
  }
  {
    name = "vscode as the default editor states code in EDITOR";
    outcome = session_variables homes;
    expectation = [
      {
        name = "EDITOR";
        value = "code";
        separator = null;
      }
    ];
  }
  {
    name = "vscode beside another default editor states no EDITOR";
    outcome = second_editor_variables;
    expectation = [ ];
  }
  {
    name = "vscode chooses Wayland itself wherever its session offers it";
    outcome = wayland_presence keyring_outcome;
    expectation = true;
  }
  {
    name = "vscode retains its own icons unless its setting names a theme of icons";
    outcome = {
      plain = (outcome_settings plain_outcome)."workbench.iconTheme" or null;
      stated = (outcome_settings icon_outcome)."workbench.iconTheme" or null;
    };
    expectation = {
      plain = null;
      stated = "vscode-icons";
    };
  }
  {
    name = "vscode renews the registry of its extensions and sorts its activity bar";
    outcome = activation_program_names;
    expectation = [
      "vscode-extension-registry"
      "vscode-view-order"
    ];
  }
  {
    name = "the directories of vscode persist";
    outcome = persistence;
    expectation = [
      ".vscode"
      ".config/Code"
    ];
  }
  {
    name = "vscode gives the shell no alias by default";
    outcome = shell_aliases;
    expectation = { };
  }
  {
    name = "a declared alias of vscode reaches the shell";
    outcome = (editor_instance { shell.aliases.vsc = "code ."; }).interface.aliases;
    expectation.vsc = "code .";
  }
  {
    name = "vscode names its command";
    outcome = {
      inherit (interface) application surface;
      difference = comparison_summary interface.comparison.difference;
      merge = comparison_summary interface.comparison.merge;
    };
    expectation = {
      application = {
        command = "code";
        media_types = [ ];
      };
      surface = "window";
      difference = {
        inherit program;
        arguments = [
          "--wait"
          "--diff"
        ];
        files = [
          "original"
          "revision"
        ];
      };
      merge = {
        inherit program;
        arguments = [
          "--wait"
          "--merge"
        ];
        files = [
          "current_version"
          "incoming_version"
          "base"
          "result"
        ];
      };
    };
  }
  {
    name = "vscode offers Linux its desktop entry";
    outcome = default_assembly.realization.applications;
    expectation = [
      {
        command = "code";
        desktop_entry = "code.desktop";
        window_class = null;
      }
    ];
  }
  {
    name = "vscode installs twenty-six extensions of the marketplace by default";
    outcome = {
      marketplace = length filled_extensions.packages.marketplace;
      machine = length filled_extensions.packages.machine;
    };
    expectation = {
      marketplace = 26;
      machine = 0;
    };
  }
  {
    name = "vscode names no program of neovim and no binding of which-key by default";
    outcome = {
      inherit (filled_extensions.neovim) program;
      inherit (filled_extensions.which_key) bindings;
    };
    expectation = {
      program = null;
      bindings = [ ];
    };
  }
  {
    name = "an extension is linked below its identifier in the directory of the extensions";
    outcome = map link_path machine_links;
    expectation = [ ".vscode/extensions/publisher.extension" ];
  }
  {
    name = "an extension is linked to the directory of its package";
    outcome = map store_target machine_links;
    expectation = [ [ ] ];
  }
  {
    name = "a binding of which-key is a binding of the settings of the user";
    outcome =
      length
        (source_document (settings_source {
          extensions.which_key.bindings = [ binding ];
        }))."whichkey.bindings";
    expectation = 1;
  }
  {
    name = "the program of neovim is the neovim of vscode-neovim";
    outcome =
      (source_document (settings_source {
        extensions.neovim.program = "/bin/nvim";
      }))."vscode-neovim.neovimExecutablePaths.linux";
    expectation = "/bin/nvim";
  }
  {
    name = "a keyring of the flavor makes vscode retain its secrets in it";
    outcome = {
      keyring = password_store keyring_outcome;
      keyring_absence = password_store plain_outcome;
    };
    expectation = {
      keyring = "gnome-libsecret";
      keyring_absence = null;
    };
  }
  {
    name = "the ligatures of the monospace font turn those of vscode on or off";
    outcome = map ligature_summary [
      (outcome_settings small_font_outcome)
      (outcome_settings plain_font_outcome)
      (outcome_settings plain_outcome)
    ];
    expectation = [
      {
        editor = true;
        terminal = true;
      }
      {
        editor = false;
        terminal = false;
      }
      {
        editor = null;
        terminal = null;
      }
    ];
  }
  {
    name = "the monospace font of the appearance is every font of vscode";
    outcome = font_summary (outcome_settings small_font_outcome);
    expectation = {
      family = "Lilex";
      terminal_family = "Lilex";
      size = 12;
    };
  }
  {
    name = "without a monospace font vscode retains its own fonts";
    outcome = font_summary (outcome_settings plain_outcome);
    expectation = {
      family = null;
      terminal_family = null;
      size = null;
    };
  }
  {
    name = "without an exception the size of the appearance reaches vscode";
    outcome = (font_summary (outcome_settings large_font_outcome)).size;
    expectation = 20;
  }
  {
    name = "a size of 17 stated at the editor wins over the size of the appearance";
    outcome = map outcome_size [
      small_exception_outcome
      large_exception_outcome
    ];
    expectation = [
      17
      17
    ];
  }
  {
    name = "vscode and zed both take the exception of 17 of their node in one machine";
    outcome = {
      errors = map cymenixos.error.description font_machine_errors;
      vscode = vscode_size 20;
      zed = zed_size 20;
      identities = map (machine_identity 20) [
        "vscode"
        "zed"
      ];
    };
    expectation = {
      errors = [ ];
      vscode = 17;
      zed = 17;
      identities = [
        true
        true
      ];
    };
  }
  {
    name = "the default terminal of the account is the external terminal of vscode";
    outcome = (outcome_settings terminal_outcome)."terminal.external.linuxExec";
    expectation = "kitty";
  }
  {
    name = "terminals without a default terminal give vscode no external terminal";
    outcome =
      (outcome_settings undecided_terminal_outcome)."terminal.external.linuxExec"
        or null;
    expectation = null;
  }
  {
    name = "the package of vscode is a derivation, never a text";
    outcome = settings_errors { package = "vscode"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a binding of which-key without its name misses a field";
    outcome = settings_errors {
      extensions.which_key.bindings = [
        {
          key = "f";
          kind = "bindings";
        }
      ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a binding of which-key is a group, a command or a list of commands";
    outcome = settings_errors {
      extensions.which_key.bindings = [ (binding // { kind = "shortcut"; }) ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a binding inside a group of which-key is never a group";
    outcome = settings_errors {
      extensions.which_key.bindings = [
        (
          binding
          // {
            bindings = [
              {
                key = "o";
                name = "Open";
                kind = "bindings";
              }
            ];
          }
        )
      ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the palette of the theme of its user colors vscode";
    outcome = {
      dark = theme_summary dark_settings;
      light = (theme_summary (themed_settings "light_mode")).theme;
    };
    expectation = {
      dark = {
        theme = "One Dark Darker";
        background = "#24273a";
        accent = "#8aadf4";
        error = "#ed8796";
      };
      light = "Default Light Modern";
    };
  }
  {
    name = "vscode without a theme retains its own theme";
    outcome = theme_summary (outcome_settings plain_outcome);
    expectation = {
      theme = null;
      background = null;
      accent = null;
      error = null;
    };
  }
  {
    name = "a node that declines the theme and the monospace font retains vscode on its own";
    outcome = {
      theme = theme_summary declined_settings;
      font = font_summary declined_settings;
      ligatures = ligature_summary declined_settings;
    };
    expectation = {
      theme = {
        theme = null;
        background = null;
        accent = null;
        error = null;
      };
      font = {
        family = null;
        terminal_family = null;
        size = null;
      };
      ligatures = {
        editor = null;
        terminal = null;
      };
    };
  }
  {
    name = "the order of the views quotes every value it writes and waits for a locked database";
    outcome = map view_order_presence [
      ".*printf \"'%s'\" \"[$][{]1//[\\]'/[\\]'[\\]'[}]\".*"
      ".*set value = '[$]updated'.*"
      ".*sqlite3 -cmd \"[.]timeout 5000\".*"
      ".*locked, order unchanged\" >&2\n *exit 0\n.*"
    ];
    expectation = [
      true
      false
      true
      true
    ];
  }
  {
    name = "vscode opens a file at a line with goto";
    outcome = map argument_text interface.position.invocation.arguments;
    expectation = [
      "--goto"
      "@file@:@line@"
    ];
  }
]
