{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling packages;
  inherit (builtins)
    concatMap
    concatStringsSep
    head
    lessThan
    match
    sort
    ;
  inherit (packages) writeText;
  inherit (fixture)
    entry_paths
    file_source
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
  assembly_source =
    assembly: file_source association_path assembly.realization.home;
  outcome_source =
    outcome: file_source association_path outcome.interface.realization.home;
  viewer_machine = machine {
    applications = {
      associations.adapter = "xdg_mime";
    }
    // viewers;
  };
  role_path = role: "preferences.alice.flavors.console.applications.${role}";
  role_application =
    role: viewer_machine.outcome.interfaces.${role_path role}.application;
  role_entry =
    role:
    viewer_machine.outcome.realizations.${role_path role}.applications.desktop_entry;
  claim = desktop_entry: media_type: { inherit desktop_entry media_type; };
  application_claims =
    role:
    let
      inherit (role_application role) media_types;
    in
    map (claim (role_entry role)) media_types;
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
  alice_location = "preferences.alice.flavors.console.applications.associations";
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
    files = {
      manager = { };
      sharing = { };
    };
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
  application = command: {
    inherit command;
    media_types = [ "image/gif" ];
  };
  tool = default_selection: command: {
    inherit default_selection;
    application = application command;
  };
  naming = command: desktop_entry: {
    value = { inherit command desktop_entry; };
  };
  realized_roles =
    namings: roles: roles // { realizations.applications = namings; };
  rivals =
    realized_roles
      [
        (naming "player" "player.desktop")
        (naming "viewer" "viewer.desktop")
      ]
      (
        absent_roles
        // {
          media.player.mpv = tool false "player";
          images = absent_roles.images // {
            viewer.swayimg = tool false "viewer";
          };
        }
      );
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
      dependencies = realized_roles [ (naming "editor" "editor.desktop") ] (
        absent_roles
        // {
          text = absent_roles.text // {
            editors.neovim = tool default "editor";
          };
        }
      );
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
  browser = default_selection: command: {
    inherit default_selection;
    application = {
      inherit command;
      media_types = [ "text/html" ];
    };
  };
  browsing =
    default_browser:
    xdg_mime.implementation {
      node = node { };
      dependencies =
        realized_roles
          [
            (naming "firefox" "firefox.desktop")
            (naming "brave" "brave.desktop")
          ]
          (
            absent_roles
            // {
              browsers = {
                firefox = browser (default_browser == "firefox") "firefox";
                brave = browser (default_browser == "brave") "brave";
              };
            }
          );
    };
  launching = xdg_mime.implementation {
    node = node { };
    dependencies =
      realized_roles [ (naming "EpicGamesLauncher" "epic-games-launcher.desktop") ]
        (
          absent_roles
          // {
            games.launchers.epic.application = {
              command = "EpicGamesLauncher";
              media_types = [ "x-scheme-handler/com.epicgames.launcher" ];
            };
          }
        );
  };
  launching_file = association_file [
    "x-scheme-handler/com.epicgames.launcher=epic-games-launcher.desktop"
  ];
  chosen_browsing = browsing "brave";
  undecided_browsing = browsing null;
  error_variant = stated_error: stated_error.variant;
  variables =
    outcome: fixture.session_variables outcome.interface.realization.home;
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
    name = "xdg_mime writes the associations and installs no program that opens them";
    outcome = {
      files = entry_paths "files" default_assembly.realization.home;
      programs = program_names default_assembly.realization.home;
    };
    expectation = {
      files = [ association_path ];
      programs = [ ];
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
    name = "an account whose roles claim no media type has no associations";
    outcome = entry_paths "files" empty.realization.home;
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
        "${alice_location}.defaults.text/plain: dependency terminal "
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
        "${alice_location}.defaults.text/plain: "
        + "expected a role with a desktop entry, "
        + "found text.viewer without one"
      )
    ];
  }
  {
    name = "a media type that two roles claim is an error that names both";
    outcome = map error_variant rivalry.errors;
    expectation = [ "offer_collision" ];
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
        daily_editor.realization.home ++ daily_browser.realization.home
      );
    expectation = [ ];
  }
  {
    name = "a launcher of games opens the links of its scheme";
    outcome = outcome_source launching;
    expectation = launching_file;
  }
  {
    name = "xdg_mime offers the root its program association-cache as a cache of the programs";
    outcome =
      let
        root_work = head default_assembly.realization.root;
      in
      map (match ".*/bin/(association-cache)") root_work.program_caches;
    expectation = [ [ "association-cache" ] ];
  }
]
