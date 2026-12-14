{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling type;
  inherit (fixture) instance program_names;
  inherit (cymenixos.tree) nodes;
  adapter = nodes."flavors/applications/documents/office".adapters.libreoffice;
  applications.documents.office.adapter = [ "libreoffice" ];
  key = "documents.office.adapters.libreoffice";
  default_assembly = instance { inherit applications key; };
  bob_instance = instance {
    inherit applications key;
    user = "bob";
  };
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
    name = "a machine whose flavor names libreoffice assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "libreoffice installs its program for every user of the flavor";
    outcome = {
      alice = program_names default_assembly.realization.home;
      bob = program_names bob_instance.realization.home;
    };
    expectation = {
      alice = [ "libreoffice" ];
      bob = [ "libreoffice" ];
    };
  }
  {
    name = "libreoffice starts from its start center and names no media type";
    outcome = default_assembly.interface;
    expectation = {
      default_selection = false;
      aliases = { };
      application = {
        command = "libreoffice";
        media_types = [ ];
      };
    };
  }
  {
    name = "libreoffice offers Linux its desktop entry";
    outcome = default_assembly.realization.applications;
    expectation = [
      {
        command = "libreoffice";
        desktop_entry = "startcenter.desktop";
        window_class = null;
      }
    ];
  }
  {
    name = "the package of libreoffice is libreoffice of nixpkgs by default";
    outcome = filled_settings.package.pname;
    expectation = "libreoffice";
  }
  {
    name = "the package of libreoffice is a derivation, never a text";
    outcome = settings_errors { package = "libreoffice"; };
    expectation = [ "type_mismatch" ];
  }
]
