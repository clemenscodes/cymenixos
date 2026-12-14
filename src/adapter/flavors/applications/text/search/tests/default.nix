{ cymenixos }:
let
  inherit (cymenixos)
    cost
    filling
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
    outcome = search.adapters.name;
    expectation = "list";
  }
  {
    name = "every tool of the search of text is one of a list of adapters";
    outcome = search.adapters.name;
    expectation = "list";
  }
  {
    name = "a search reads hidden files and excludes no path by default";
    outcome = filled_settings.paths;
    expectation = {
      hidden_files = true;
      exclusions = [ ];
    };
  }
  {
    name = "a search distinguishes capitals once the pattern has one by default";
    outcome = filled_settings.case;
    expectation = "capital_distinction";
  }
  {
    name = "a search leaves the width and the preview of a line to its tools by default";
    outcome = filled_settings.lines;
    expectation = {
      width = null;
      preview = null;
    };
  }
  {
    name = "a line of a search may leave its width to the tools";
    outcome = settings_errors { lines.width = null; };
    expectation = [ ];
  }
  {
    name = "hidden files are a boolean, never a text";
    outcome = settings_errors { paths.hidden_files = "inclusion"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the case of a search is no word outside its three ways";
    outcome = settings_errors { case = "smart"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the preview of a line is a boolean, never a text";
    outcome = settings_errors { lines.preview = "ellipsis"; };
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
    outcome = filled_settings.appearance.theme.name;
    expectation = null;
  }
  {
    name = "a tool of the search of text offers its program and its listing of lines";
    outcome = map variant (
      type.errors {
        type = search.interface;
        value = {
          program = "/bin/rg";
          line_listing = "/bin/rg-lines";
        };
      }
    );
    expectation = [ ];
  }
  {
    name = "a tool of the search of text without its listing of lines misses a field";
    outcome = map variant (
      type.errors {
        type = search.interface;
        value.program = "/bin/rg";
      }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "a tool of the search of text without its program misses a field";
    outcome = map variant (
      type.errors {
        type = search.interface;
        value.line_listing = "/bin/rg-lines";
      }
    );
    expectation = [ "field_absence" ];
  }
]
