{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling type;
  inherit (builtins)
    head
    match
    readFile
    ;
  inherit (cymenixos.packages) writeText;
  inherit (fixture) instance program_names entry_paths;
  key = "development.version_control.forges.adapters.gh";
  port_node =
    cymenixos.tree.nodes."flavors/applications/development/version_control/forges";
  adapter = port_node.adapters.gh;
  version_control = {
    adapter = [ "git" ];
    forges.adapter = [ "gh" ];
  };
  plain_instance = instance {
    applications.development = { inherit version_control; };
    inherit key;
  };
  themed_instance = instance {
    applications.development = { inherit version_control; };
    flavor.appearance.theme.adapter = "catppuccin";
    inherit key;
  };
  exception_instance = instance {
    applications.development.version_control = version_control // {
      forges = {
        adapter = [ "gh" ];
        appearance.theme.palette.accent = "#ff0000";
      };
    };
    flavor.appearance.theme.adapter = "catppuccin";
    inherit key;
  };
  dashboard_template = readFile ../foreign_code/gh-dash.yml;
  configuration_source =
    assembly: fixture.file_source ".config/gh/config.yml" assembly.realization.home;
  protocol_instance = instance {
    applications.development.version_control = version_control // {
      forges = {
        adapter = [ "gh" ];
        protocol = "ssh";
      };
    };
    inherit key;
  };
  configuration_file =
    protocol_text:
    "${writeText "config.yml" "%YAML 1.1\n---\n${protocol_text}version: 1\n"}";
  dashboard_text =
    palette: cymenixos.appearance.palette_text palette dashboard_template;
  dashboard_file = palette: writeText "config.yml" (dashboard_text palette);
  dashboard_source =
    assembly:
    fixture.file_source ".config/gh-dash/config.yml" assembly.realization.home;
  primary_color =
    text:
    match ".*\n    border:\n      faint: '[^']*'\n      primary: '([^']*)'\n.*" text;
  theme_adapter =
    cymenixos.tree.nodes."flavors/appearance/theme".adapters.catppuccin;
  theme_settings = filling {
    type = theme_adapter.settings;
    value = { };
  };
  flavor_palette =
    (theme_adapter.implementation {
      node.shape.corner_radius = null;
      settings = theme_settings;
    }).interface.palette;
  exception_palette = flavor_palette // {
    accent = "#ff0000";
  };
  token_instance = instance {
    applications.development.version_control = version_control // {
      forges = {
        adapter = [ "gh" ];
        adapters.gh.token = fixture.secret;
      };
    };
    inherit key;
  };
  token_path = fixture.published_secret "alice" "gh/token";
  token_text =
    (head token_instance.realization.shell).initialization.body.z_shell;
  shell_absence = plain_instance.realization.shell == [ ];
  credential_address = credential: credential.address;
  credential_program = credential: credential.invocation.program;
  argument_text = argument: argument.text;
  credential_arguments =
    credential: map argument_text credential.invocation.arguments;
  inherit (plain_instance.interface) credentials;
  program_pattern = "/nix/store/[a-z0-9]+-gh-[0-9.]+/bin/gh";
  program_match =
    credential: match program_pattern (credential_program credential);
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
  filled_settings = filling {
    type = adapter.settings;
    value = { };
  };
in
[
  {
    name = "a flavor with gh assembles without an error";
    outcome = plain_instance.errors;
    expectation = [ ];
  }
  {
    name = "gh and its dashboard are programs of the account";
    outcome = program_names plain_instance.realization.home;
    expectation = [
      "gh"
      "gh-dash"
    ];
  }
  {
    name = "gh writes its configuration in the home without a theme";
    outcome = entry_paths "files" plain_instance.realization.home;
    expectation = [ ".config/gh/config.yml" ];
  }
  {
    name = "gh writes the configuration of its dashboard with a theme";
    outcome = entry_paths "files" themed_instance.realization.home;
    expectation = [
      ".config/gh/config.yml"
      ".config/gh-dash/config.yml"
    ];
  }
  {
    name = "the configuration of the dashboard is its template filled with the palette";
    outcome = dashboard_source themed_instance;
    expectation = "${dashboard_file flavor_palette}";
  }
  {
    name = "the accent of the palette is the primary color of the borders of the dashboard";
    outcome = primary_color (dashboard_text flavor_palette);
    expectation = [ "#8aadf4" ];
  }
  {
    name = "the exception of the appearance of the forge wins over the theme";
    outcome = dashboard_source exception_instance;
    expectation = "${dashboard_file exception_palette}";
  }
  {
    name = "gh links its dashboard as an extension";
    outcome = entry_paths "links" plain_instance.realization.home;
    expectation = [ ".local/share/gh/extensions/gh-dash" ];
  }
  {
    name = "gh offers the credentials of github and of its gists";
    outcome = map credential_address credentials;
    expectation = [
      "https://github.com"
      "https://gist.github.com"
    ];
  }
  {
    name = "a credential of gh invokes gh of its package";
    outcome = map program_match credentials;
    expectation = [
      [ ]
      [ ]
    ];
  }
  {
    name = "a credential of gh requests the credential of git from gh";
    outcome = map credential_arguments credentials;
    expectation = [
      [
        "auth"
        "git-credential"
      ]
      [
        "auth"
        "git-credential"
      ]
    ];
  }
  {
    name = "gh uses the packages gh and gh-dash by default";
    outcome = {
      command_line = filled_settings.packages.command_line.pname;
      dashboard = filled_settings.packages.dashboard.pname;
    };
    expectation = {
      command_line = "gh";
      dashboard = "gh-dash";
    };
  }
  {
    name = "a package of gh is a derivation, never a text";
    outcome = settings_errors { packages.command_line = "gh"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "gh leaves the protocol to itself by default";
    outcome = configuration_source plain_instance;
    expectation = configuration_file "";
  }
  {
    name = "the protocol of the forges reaches the configuration of gh";
    outcome = configuration_source protocol_instance;
    expectation = configuration_file "git_protocol: ssh\n";
  }
  {
    name = "an editor is no setting of gh, which starts that of the session";
    outcome = settings_errors { editor = "nvim"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the token of gh is exported as GH_TOKEN in every interactive zsh from its secret";
    outcome = {
      plain = shell_absence;
      token =
        match ".*export GH_TOKEN=\"[$][(]<\"${token_path}\"[)]\".*" token_text != null;
      secrets = cymenixos.linux.field_values [
        "secrets"
      ] token_instance.realization.home;
    };
    expectation = {
      plain = true;
      token = true;
      secrets = [
        {
          name = "gh/token";
          source = "${fixture.secret}";
          owner = "alice";
          mode = "0400";
          provision_path = null;
        }
      ];
    };
  }
]
