{ cymenixos, platform }:
let
  inherit (cymenixos) filling packages;
  inherit (builtins)
    concatMap
    concatStringsSep
    lessThan
    sort
    ;
  inherit (packages) writeText;
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    entry_paths
    file_source
    implementation_values
    instance
    machine
    program_names
    ;
  key = "associations";
  association_path = ".config/mimeapps.list";
  zathura_entry = "org.pwmt.zathura-pdf-mupdf.desktop";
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
    media.player.adapter = [ "mpv" ];
    images.viewer.adapter = [ "swayimg" ];
    documents.viewer = {
      default_viewer = "zathura";
      adapter = [ "zathura" ];
    };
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
      text.viewer = {
        default_viewer = "bat";
        adapter = [ "bat" ];
      };
    };
    alice.applications.associations.defaults."text/plain" = "text.viewer";
  };
  association_text =
    lines:
    let
      line_text = concatStringsSep "\n" lines;
    in
    ''
      [Added Associations]
      ${line_text}

      [Default Applications]
      ${line_text}
    '';
  association_file =
    lines: "${writeText "mimeapps.list" (association_text lines)}";
  assembly_source = assembly: file_source association_path assembly.contributions;
  outcome_source =
    outcome: file_source association_path (implementation_values outcome);
  viewer_machine = machine {
    applications = {
      associations.adapter = "xdg_mime";
    }
    // viewers;
  };
  role_application =
    role:
    let
      path = "preferences.alice.flavors.console.applications.${role}";
    in
    viewer_machine.outcome.interfaces.${path}.application;
  claim = desktop_entry: media_type: { inherit desktop_entry media_type; };
  application_claims =
    role:
    let
      inherit (role_application role) desktop_entry media_types;
    in
    map (claim desktop_entry) media_types;
  viewer_claims = concatMap application_claims [
    "media.player.adapters.mpv"
    "images.viewer.adapters.swayimg"
    "documents.viewer.adapters.zathura"
  ];
  claim_order =
    first_claim: second_claim:
    lessThan first_claim.media_type second_claim.media_type;
  claim_line =
    stated_claim: "${stated_claim.media_type}=${stated_claim.desktop_entry}";
  claim_lines = claims: map claim_line (sort claim_order claims);
  viewer_file = association_file (claim_lines viewer_claims);
  plain_text_claim = claim zathura_entry "text/plain";
  chosen_file = association_file (
    claim_lines (viewer_claims ++ [ plain_text_claim ])
  );
  section_file = writeText "mimeapps.list" (
    "[Added Associations]\nimage/gif=viewer.desktop\n\n"
    + "[Default Applications]\nimage/gif=viewer.desktop\n"
  );
  descriptions = assembly: map cymenixos.error.description assembly.errors;
  alice_place = "preferences.alice.flavors.console.applications.associations";
  xdg_mime =
    cymenixos.tree.nodes."flavors/applications/associations".adapters.xdg_mime;
  absent_roles = {
    browsers = { };
    chat.clients = { };
    development.version_control.clients = { };
    documents = {
      office = { };
      viewer = { };
    };
    files.manager = { };
    games.launchers = { };
    images = {
      editor = { };
      viewer = { };
    };
    mail.clients = { };
    media.player = { };
    package_manager = { };
    terminal = { };
    text = {
      editors = { };
      viewer = { };
    };
  };
  application = desktop_entry: {
    command = "program";
    inherit desktop_entry;
    media_types = [ "image/gif" ];
  };
  tool = default: desktop_entry: {
    inherit default;
    application = application desktop_entry;
  };
  rivals = absent_roles // {
    media.player.mpv = tool false "player.desktop";
    images = absent_roles.images // {
      viewer.swayimg = tool false "viewer.desktop";
    };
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
  editing =
    default:
    xdg_mime.implementation {
      node = node { };
      dependencies = absent_roles // {
        text = absent_roles.text // {
          editors.neovim = tool default "editor.desktop";
        };
      };
    };
  editors = editing true;
  undecided = editing false;
  chatting = stated {
    applications = {
      chat.clients.adapter = [
        "discord"
        "element"
        "teams_for_linux"
      ];
    };
  };
  chatting_file = association_file [
    "x-scheme-handler/discord=discord.desktop"
    "x-scheme-handler/element=element-desktop.desktop"
    "x-scheme-handler/io.element.desktop=element-desktop.desktop"
    "x-scheme-handler/msteams=teams-for-linux.desktop"
  ];
  browser = default: desktop_entry: {
    inherit default;
    application = {
      command = "browser";
      inherit desktop_entry;
      media_types = [ "text/html" ];
    };
  };
  browsing =
    default_browser:
    xdg_mime.implementation {
      node = node { };
      dependencies = absent_roles // {
        browsers = {
          firefox = browser (default_browser == "firefox") "firefox.desktop";
          brave = browser (default_browser == "brave") "brave.desktop";
        };
      };
    };
  launching = xdg_mime.implementation {
    node = node { };
    dependencies = absent_roles // {
      games.launchers.epic.application = {
        command = "EpicGamesLauncher";
        desktop_entry = "epic-games-launcher.desktop";
        media_types = [ "x-scheme-handler/com.epicgames.launcher" ];
      };
    };
  };
  launching_file = association_file [
    "x-scheme-handler/com.epicgames.launcher=epic-games-launcher.desktop"
  ];
  chosen_browsing = browsing "brave";
  undecided_browsing = browsing null;
  error_variant = stated_error: stated_error.variant;
  variables = outcome: fixture.session_variables (implementation_values outcome);
  daily_editor = stated {
    applications.text.editors = {
      adapter = [ "neovim" ];
      default_editor = "neovim";
    };
  };
  daily_browser = stated {
    applications.browsers = {
      adapter = [ "firefox" ];
      default_browser = "firefox";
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
    outcome = assembly_source default_assembly;
    expectation = viewer_file;
  }
  {
    name = "the associations are added and are the defaults";
    outcome = outcome_source decided;
    expectation = "${section_file}";
  }
  {
    name = "a person whose roles claim no media type has no associations";
    outcome = entry_paths "files" empty.contributions;
    expectation = [ ];
  }
  {
    name = "a default adds a media type that no role claims";
    outcome = assembly_source chosen;
    expectation = chosen_file;
  }
  {
    name = "a default that names a role alice does not state is an error";
    outcome = descriptions absent;
    expectation = [
      (
        "${alice_place}.defaults.text/plain: dependency terminal "
        + "needs a node of port flavors.(flavor).applications.terminal "
        + "with an adapter"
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
      file = outcome_source decided;
    };
    expectation = {
      errors = [ ];
      file = association_file [ "image/gif=viewer.desktop" ];
    };
  }
  {
    name = "the default editor opens the media types it claims";
    outcome = outcome_source editors;
    expectation = association_file [ "image/gif=editor.desktop" ];
  }
  {
    name = "the single editor opens its media types without a default editor";
    outcome = outcome_source undecided;
    expectation = association_file [ "image/gif=editor.desktop" ];
  }
  {
    name = "every chat client opens its own links without a default client";
    outcome = {
      inherit (chatting) errors;
      file = assembly_source chatting;
    };
    expectation = {
      errors = [ ];
      file = chatting_file;
    };
  }
  {
    name = "the default adapter decides a type two adapters of one role claim";
    outcome = {
      inherit (chosen_browsing) errors;
      file = outcome_source chosen_browsing;
    };
    expectation = {
      errors = [ ];
      file = association_file [ "text/html=brave.desktop" ];
    };
  }
  {
    name = "two adapters of one role without a default adapter are a collision";
    outcome = map cymenixos.error.description undecided_browsing.errors;
    expectation = [
      (
        "defaults.text/html: different values from browsers.adapters.brave "
        + "and browsers.adapters.firefox"
      )
    ];
  }
  {
    name = "the associations name neither EDITOR nor BROWSER";
    outcome =
      variables editors
      ++ variables chosen_browsing
      ++ fixture.session_variables (
        daily_editor.contributions ++ daily_browser.contributions
      );
    expectation = [ ];
  }
  {
    name = "a launcher of games opens the links of its scheme";
    outcome = outcome_source launching;
    expectation = launching_file;
  }
]
