{ core, platform }:
let
  inherit (builtins)
    match
    readFile
    ;
  inherit (core.module_system) filling;
  fixture = import ../../../../tests/fixture { inherit core platform; };
  inherit (fixture)
    entry_paths
    file_source
    implementation_values
    instance
    program_names
    ;
  key = "associations";
  association_path = ".config/mimeapps.list";
  zathura_entry = "org.pwmt.zathura-pdf-mupdf.desktop";
  document_line = "\napplication/pdf=${zathura_entry}\n";
  stated =
    {
      applications,
      alice ? { },
    }:
    instance {
      applications = {
        associations.adapter = "xdg_mime";
      }
      // applications;
      inherit alice key;
    };
  viewers = {
    media.player.adapter = "mpv";
    images.viewer.adapter = "swayimg";
    documents.viewer.adapter = "zathura";
  };
  default_assembly = stated { applications = viewers; };
  empty = stated { applications = { }; };
  chosen = stated {
    applications = viewers;
    alice.applications.associations.defaults."text/plain" = "documents.viewer";
  };
  absent = stated {
    applications = viewers;
    alice.applications.associations.defaults."text/plain" = "terminal";
  };
  bare = stated {
    applications = viewers // {
      text.viewer.adapter = "bat";
    };
    alice.applications.associations.defaults."text/plain" = "text.viewer";
  };
  association_text =
    assembly: readFile (file_source association_path assembly.contributions);
  text_presence = pattern: text: match ".*${pattern}.*" text != null;
  plain_text = association_text default_assembly;
  chosen_text = association_text chosen;
  descriptions = assembly: map core.error.description assembly.errors;
  alice_place = "preferences.alice.flavors.console.applications.associations";
  xdg_mime =
    platform.tree.nodes."flavors/applications/associations".adapters.xdg_mime;
  absent_roles = {
    browsers = null;
    "browsers.(browser)" = { };
    "chat.clients" = null;
    "chat.clients.(client)" = { };
    "development.version_control.clients" = null;
    "development.version_control.clients.(client)" = { };
    "documents.office" = null;
    "documents.viewer" = null;
    "files.manager" = null;
    "images.editor" = null;
    "images.viewer" = null;
    "media.player" = null;
    package_manager = null;
    terminal = null;
    "text.editors" = null;
    "text.editors.(editor)" = { };
    "text.viewer" = null;
  };
  application = desktop_entry: {
    command = "program";
    inherit desktop_entry;
    media_types = [ "image/gif" ];
  };
  editor_application = application "editor.desktop";
  rivals = absent_roles // {
    "media.player" = application "player.desktop";
    "images.viewer" = application "viewer.desktop";
  };
  node =
    defaults:
    filling {
      type = xdg_mime.port.settings;
      value = { inherit defaults; };
    };
  rivalry = xdg_mime.implementation {
    node = node { };
    dependencies = rivals;
  };
  decided = xdg_mime.implementation {
    node = node { "image/gif" = "images.viewer"; };
    dependencies = rivals;
  };
  decided_text = readFile (
    file_source association_path (implementation_values decided)
  );
  editors = xdg_mime.implementation {
    node = node { };
    dependencies = absent_roles // {
      "text.editors" = {
        settings.default_editor = "daily_editor";
        entries = { };
      };
      "text.editors.(editor)".daily_editor.application = editor_application;
    };
  };
  editor_text = readFile (
    file_source association_path (implementation_values editors)
  );
  undecided = xdg_mime.implementation {
    node = node { };
    dependencies = absent_roles // {
      "text.editors" = {
        settings.default_editor = null;
        entries = { };
      };
      "text.editors.(editor)".daily_editor.application = editor_application;
    };
  };
  chatting = stated {
    applications = {
      chat.clients = {
        discord.adapter = "discord";
        element.adapter = "element";
        teams.adapter = "teams_for_linux";
      };
    };
  };
  chatting_text = association_text chatting;
  discord_line = "\nx-scheme-handler/discord=discord.desktop\n";
  element_line = "\nx-scheme-handler/element=element-desktop.desktop\n";
  teams_line = "\nx-scheme-handler/msteams=teams-for-linux.desktop\n";
  browser_application = desktop_entry: {
    command = "browser";
    inherit desktop_entry;
    media_types = [ "text/html" ];
  };
  browsing =
    default_browser:
    xdg_mime.implementation {
      node = node { };
      dependencies = absent_roles // {
        browsers = {
          settings = { inherit default_browser; };
          entries = { };
        };
        "browsers.(browser)" = {
          daily_browser = browser_application "daily.desktop";
          spare_browser = browser_application "spare.desktop";
        };
      };
    };
  chosen_browsing = browsing "spare_browser";
  chosen_browsing_text = readFile (
    file_source association_path (implementation_values chosen_browsing)
  );
  undecided_browsing = browsing null;
  undecided_text = readFile (
    file_source association_path (implementation_values undecided)
  );
  error_variant = stated_error: stated_error.variant;
  variables = outcome: fixture.session_variables (implementation_values outcome);
  daily_editor = stated {
    applications.text.editors = {
      default_editor = "daily_editor";
      daily_editor.adapter = "neovim";
    };
  };
  daily_browser = stated {
    applications.browsers = {
      default_browser = "daily_browser";
      daily_browser.adapter = "firefox";
    };
  };
in
[
  {
    name = "a machine with the associations of xdg_mime assembles";
    outcome = default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "xdg_mime places the associations and installs xdg-utils";
    outcome = {
      files = entry_paths "files" default_assembly.contributions;
      programs = program_names default_assembly.contributions;
    };
    expectation = {
      files = [ association_path ];
      programs = [ "xdg-utils" ];
    };
  }
  {
    name = "every role opens the media types it claims";
    outcome = {
      video = text_presence "\nvideo/mp4=mpv.desktop\n" plain_text;
      image = text_presence "\nimage/png=swayimg.desktop\n" plain_text;
      document = text_presence document_line plain_text;
    };
    expectation = {
      video = true;
      image = true;
      document = true;
    };
  }
  {
    name = "the associations are added and are the defaults";
    outcome = {
      added = text_presence "[[]Added Associations[]]\n" plain_text;
      defaults = text_presence "\n[[]Default Applications[]]\n" plain_text;
    };
    expectation = {
      added = true;
      defaults = true;
    };
  }
  {
    name = "a person whose roles claim no media type has no associations";
    outcome = entry_paths "files" empty.contributions;
    expectation = [ ];
  }
  {
    name = "a default adds a media type that no role claims";
    outcome = text_presence "\ntext/plain=${zathura_entry}\n" chosen_text;
    expectation = true;
  }
  {
    name = "a default that names a role alice does not state is an error";
    outcome = descriptions absent;
    expectation = [
      (
        "${alice_place}.defaults.text/plain: the dependency terminal "
        + "needs a node of the port flavors.(flavor).applications.terminal "
        + "with an adapter, and the configuration states none"
      )
    ];
  }
  {
    name = "a default that names a role without a desktop entry is an error";
    outcome = descriptions bare;
    expectation = [
      (
        "${alice_place}.defaults.text/plain: "
        + "expected a role with a desktop entry, "
        + "found text.viewer without one"
      )
    ];
  }
  {
    name = "a media type that two roles claim is an error that names both";
    outcome = map error_variant rivalry.errors;
    expectation = [ "contribution_collision" ];
  }
  {
    name = "a default decides a media type that two roles claim";
    outcome = {
      inherit (decided) errors;
      line = text_presence "\nimage/gif=viewer.desktop\n" decided_text;
    };
    expectation = {
      errors = [ ];
      line = true;
    };
  }
  {
    name = "the default editor opens the media types it claims";
    outcome = text_presence "\nimage/gif=editor.desktop\n" editor_text;
    expectation = true;
  }
  {
    name = "the single editor opens its media types without a default editor";
    outcome = text_presence "\nimage/gif=editor.desktop\n" undecided_text;
    expectation = true;
  }
  {
    name = "every chat client opens its own links without a default client";
    outcome = {
      inherit (chatting) errors;
      discord = text_presence discord_line chatting_text;
      element = text_presence element_line chatting_text;
      teams = text_presence teams_line chatting_text;
    };
    expectation = {
      errors = [ ];
      discord = true;
      element = true;
      teams = true;
    };
  }
  {
    name = "the default entry decides a type two entries of one role claim";
    outcome = {
      inherit (chosen_browsing) errors;
      line = text_presence "\ntext/html=spare.desktop\n" chosen_browsing_text;
    };
    expectation = {
      errors = [ ];
      line = true;
    };
  }
  {
    name = "two entries of one role without a default entry are a collision";
    outcome = map core.error.description undecided_browsing.errors;
    expectation = [
      (
        "defaults.text/html: the contributors browsers.daily_browser and "
        + "browsers.spare_browser state it with different values"
      )
    ];
  }
  {
    name = "the command of the default editor is EDITOR in every session";
    outcome = variables editors;
    expectation = [
      {
        name = "EDITOR";
        value = "program";
      }
    ];
  }
  {
    name = "the command of the default browser is BROWSER in every session";
    outcome = variables chosen_browsing;
    expectation = [
      {
        name = "BROWSER";
        value = "browser";
      }
    ];
  }
  {
    name = "entries without a default entry name no command";
    outcome = variables undecided_browsing ++ variables undecided;
    expectation = [ ];
  }
  {
    name = "the default editor and browser of the assembly name nvim and firefox";
    outcome = fixture.session_variables (
      daily_editor.contributions ++ daily_browser.contributions
    );
    expectation = [
      {
        name = "EDITOR";
        value = "nvim";
        separator = null;
      }
      {
        name = "BROWSER";
        value = "firefox";
        separator = null;
      }
    ];
  }
]
