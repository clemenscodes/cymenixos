{ cymenixos }:
let
  inherit (cymenixos)
    cost
    filling
    presence
    type
    ;
  search = import ../. { inherit cymenixos; };
  filled_settings = filling {
    type = search.settings;
    value = { };
  };
  variant = stated_error: stated_error.variant;
  settings_errors =
    value:
    let
      stated_errors = type.errors {
        type = search.settings;
        inherit value;
      };
    in
    map variant stated_errors;
  marker_name = marker: marker.name;
in
[
  {
    name = "the search of text is a role of an account";
    outcome = map marker_name search.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "an adapter of the search of text costs an activation";
    outcome = search.adapter_cost;
    expectation = cost.activation;
  }
  {
    name = "a flavor may leave out the search of text";
    outcome = search.presence;
    expectation = presence.option;
  }
  {
    name = "every tool of the search of text is one of a list of adapters";
    outcome = search.adapters.name;
    expectation = "list";
  }
  {
    name = "a search reads hidden files and no path below git by default";
    outcome = filled_settings.paths;
    expectation = {
      hidden_files = "inclusion";
      exclusions = [ ".git/*" ];
    };
  }
  {
    name = "a search distinguishes capitals once the pattern has one by default";
    outcome = filled_settings.case;
    expectation = "capital_distinction";
  }
  {
    name = "a search cuts a line after 150 columns and shows its start by default";
    outcome = filled_settings.lines;
    expectation = {
      width = 150;
      overflow = "preview";
    };
  }
  {
    name = "a line of a search may have no limit";
    outcome = settings_errors { lines.width = null; };
    expectation = [ ];
  }
  {
    name = "hidden files are an inclusion or an exclusion, never a boolean";
    outcome = settings_errors { paths.hidden_files = true; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the case of a search is no word outside its three ways";
    outcome = settings_errors { case = "smart"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the overflow of a line is a preview or an omission";
    outcome = settings_errors { lines.overflow = "ellipsis"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an exclusion of a search is a text, never a number";
    outcome = settings_errors { paths.exclusions = [ 7 ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "every tool of the search of text reads the theme where the flavor has one";
    outcome =
      cymenixos.tree.ports.flavors.applications.text.search.dependencies.theme
      == type.option (type.adapter cymenixos.tree.ports.flavors.appearance.theme);
    expectation = true;
  }
  {
    name = "a search states no exception of the appearance by default";
    outcome = filled_settings.appearance.theme.presence;
    expectation = null;
  }
]
