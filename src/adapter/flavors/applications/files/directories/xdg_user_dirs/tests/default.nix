{
  cymenixos,
  fixture,
}:
let
  inherit (builtins) attrNames;
  inherit (fixture)
    entry_paths
    instance
    program_names
    session_variables
    ;
  key = "files.directories";
  directories = settings: {
    files.directories = {
      adapter = "xdg_user_dirs";
    }
    // settings;
  };
  stated =
    settings:
    instance {
      applications = directories settings;
      inherit key;
    };
  default_assembly = stated { };
  variable_name = variable: variable.name;
  variable_value = variable: variable.value;
  home_variables = settings: session_variables (stated settings).realization.home;
  plain_variables = session_variables default_assembly.realization.home;
  persistent_directories = cymenixos.linux.field_values [
    "persistence"
    "directories"
  ] default_assembly.realization.home;
  chosen = instance {
    applications = directories { };
    inherit key;
    alice.applications.files.directories.locations.music = "Audio";
  };
  bob = instance {
    applications = directories { };
    inherit key;
    alice.applications.files.directories.locations.music = "Audio";
    user = "bob";
  };
  xdg_user_dirs =
    cymenixos.tree.nodes."flavors/applications/files/directories".adapters.xdg_user_dirs;
  directories_node = cymenixos.filling {
    type = xdg_user_dirs.port.settings;
    value.collections.sources = ".local/src";
  };
  offered_value =
    collections:
    xdg_user_dirs.implementation {
      node = directories_node;
      settings = { };
      entries.user = "alice";
      dependencies.package_managers.nix = {
        application.command = "nix";
        default = true;
        inherit collections;
      };
    };
  machine_collection = {
    name = "machine_configuration";
    path = ".local/src/machine";
  };
  machine_directories = offered_value [ machine_collection ];
  machine_homes = machine_directories.interface.realization.home;
  sources_directories = offered_value [
    {
      name = "sources";
      path = "Sources";
    }
  ];
in
[
  {
    name = "a machine with the directories of xdg_user_dirs assembles";
    outcome = default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "xdg_user_dirs writes its files in the home";
    outcome = entry_paths "files" default_assembly.realization.home;
    expectation = [
      ".config/user-dirs.dirs"
      ".config/user-dirs.conf"
    ];
  }
  {
    name = "xdg_user_dirs installs its program";
    outcome = program_names default_assembly.realization.home;
    expectation = [ "xdg-user-dirs" ];
  }
  {
    name = "xdg_user_dirs creates every location and every collection";
    outcome = entry_paths "directories" default_assembly.realization.home;
    expectation = [
      "Desktop"
      "Public/isos"
      "Documents"
      "Downloads"
      "Games"
      "Music"
      "Documents/notes"
      "Pictures"
      ".local/bin"
      "Projects"
      "Public"
      "Pictures/screenshots"
      ".local/src"
      "Pictures/svg"
      "Videos"
      "Pictures/wallpaper"
    ];
  }
  {
    name = "only the locations persist across starts";
    outcome = persistent_directories;
    expectation = [
      "Desktop"
      "Documents"
      "Downloads"
      "Games"
      "Music"
      "Pictures"
      "Projects"
      "Public"
      "Videos"
    ];
  }
  {
    name = "xdg_user_dirs names every directory in a variable of the session";
    outcome = map variable_name plain_variables;
    expectation = [
      "XDG_DESKTOP_DIR"
      "XDG_ISO_DIR"
      "XDG_DOCUMENTS_DIR"
      "XDG_DOWNLOAD_DIR"
      "XDG_GAMES_DIR"
      "XDG_MUSIC_DIR"
      "XDG_NOTE_DIR"
      "XDG_PICTURES_DIR"
      "XDG_BIN_HOME"
      "XDG_PROJECTS_DIR"
      "XDG_PUBLICSHARE_DIR"
      "XDG_PUBLIC_DIR"
      "XDG_SCREENSHOT_DIR"
      "XDG_SOURCES_DIR"
      "XDG_SVG_DIR"
      "XDG_VIDEOS_DIR"
      "XDG_WALLPAPER_DIR"
      "XDG_CACHE_HOME"
      "XDG_CONFIG_HOME"
      "XDG_DATA_HOME"
      "XDG_STATE_HOME"
    ];
  }
  {
    name = "a directory xdg_user_dirs does not know is a variable of its name";
    outcome = map variable_name (home_variables {
      locations = { };
      collections.games = "Games";
    });
    expectation = [
      "XDG_GAMES_DIR"
      "XDG_CACHE_HOME"
      "XDG_CONFIG_HOME"
      "XDG_DATA_HOME"
      "XDG_STATE_HOME"
    ];
  }
  {
    name = "a collection without a path takes the path of xdg_user_dirs, or none it does not know";
    outcome = map variable_value (home_variables {
      locations = { };
      collections = {
        games = null;
        sources = null;
      };
    });
    expectation = [
      "/home/alice/.local/src"
      "/home/alice/.cache"
      "/home/alice/.config"
      "/home/alice/.local/share"
      "/home/alice/.local/state"
    ];
  }
  {
    name = "every variable of a directory names it below the home";
    outcome = map variable_value (home_variables {
      locations.downloads = "Downloads";
      collections = { };
    });
    expectation = [
      "/home/alice/Downloads"
      "/home/alice/.cache"
      "/home/alice/.config"
      "/home/alice/.local/share"
      "/home/alice/.local/state"
    ];
  }
  {
    name = "xdg_user_dirs offers every location and every collection by its name";
    outcome = attrNames default_assembly.interface.paths;
    expectation = [
      "desktop"
      "disk_images"
      "documents"
      "downloads"
      "games"
      "music"
      "notes"
      "pictures"
      "programs"
      "projects"
      "public_share"
      "screenshots"
      "sources"
      "vector_graphics"
      "videos"
      "wallpapers"
    ];
  }
  {
    name = "a path that two names share is created once";
    outcome =
      entry_paths "directories"
        (stated {
          locations.public_share = "Public";
          collections.disk_images = "Public";
        }).realization.home;
    expectation = [ "Public" ];
  }
  {
    name = "a path that a content fills is no directory of its own";
    outcome =
      entry_paths "directories"
        (stated {
          locations = { };
          collections.notes = "notes";
          contents = [
            {
              path = "notes";
              source = "/nix/store/notes";
            }
          ];
        }).realization.home;
    expectation = [ ];
  }
  {
    name = "a content is a file of the home beside the files of xdg";
    outcome =
      entry_paths "files"
        (stated {
          contents = [
            {
              path = "notes";
              source = "/nix/store/notes";
            }
          ];
        }).realization.home;
    expectation = [
      ".config/user-dirs.dirs"
      ".config/user-dirs.conf"
      "notes"
    ];
  }
  {
    name = "alice retains her music elsewhere, and bob retains the flavor";
    outcome = {
      alice = chosen.interface.paths.music;
      bob = bob.interface.paths.music;
    };
    expectation = {
      alice = "Audio";
      bob = "Music";
    };
  }
  {
    name = "a directory another role offers is a path of the interface";
    outcome = machine_directories.interface.paths.machine_configuration;
    expectation = ".local/src/machine";
  }
  {
    name = "xdg_user_dirs neither creates a offered directory nor names it in a variable";
    outcome = {
      directories = entry_paths "directories" machine_homes;
      variables = map variable_name (session_variables machine_homes);
    };
    expectation = {
      directories = [
        "Desktop"
        "Documents"
        "Downloads"
        "Games"
        "Music"
        "Pictures"
        "Projects"
        "Public"
        ".local/src"
        "Videos"
      ];
      variables = [
        "XDG_DESKTOP_DIR"
        "XDG_DOCUMENTS_DIR"
        "XDG_DOWNLOAD_DIR"
        "XDG_GAMES_DIR"
        "XDG_MUSIC_DIR"
        "XDG_PICTURES_DIR"
        "XDG_PROJECTS_DIR"
        "XDG_PUBLICSHARE_DIR"
        "XDG_PUBLIC_DIR"
        "XDG_SOURCES_DIR"
        "XDG_VIDEOS_DIR"
        "XDG_CACHE_HOME"
        "XDG_CONFIG_HOME"
        "XDG_DATA_HOME"
        "XDG_STATE_HOME"
      ];
    };
  }
  {
    name = "a directory the account states retains its path over a offered one of its name";
    outcome = sources_directories.interface.paths.sources;
    expectation = ".local/src";
  }
]
