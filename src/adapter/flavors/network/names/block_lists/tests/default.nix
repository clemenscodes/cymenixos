{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  block_lists = import ../. { inherit cymenixos; };
  variant = stated_error: stated_error.variant;
  errors =
    value:
    map variant (
      type.errors {
        type = block_lists.settings;
        inherit value;
      }
    );
  filled_settings = filling {
    type = block_lists.settings;
    value = { };
  };
in
[
  {
    name = "block lists refuse the names of advertising by default";
    outcome = filled_settings.categories;
    expectation = [ "advertising" ];
  }
  {
    name = "block lists of every category conform";
    outcome = errors {
      categories = [
        "advertising"
        "fake_news"
        "gambling"
        "pornography"
        "social_media"
      ];
    };
    expectation = [ ];
  }
  {
    name = "block lists without a category conform";
    outcome = errors { categories = [ ]; };
    expectation = [ ];
  }
  {
    name = "a category that the port does not name is refused";
    outcome = errors { categories = [ "porn" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a single category is no list";
    outcome = errors { categories = "gambling"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "block lists are no setting that the port does not declare";
    outcome = errors { exceptions = [ "example.org" ]; };
    expectation = [ "field_excess" ];
  }
  {
    name = "block lists are an option of the flavor";
    outcome = block_lists.adapters.name;
    expectation = "optional";
  }
  {
    name = "block lists belong to the machine";
    outcome = map (marker: marker.name) block_lists.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the cost of block lists is their activation";
    outcome = block_lists.adapter_cost.name;
    expectation = "activation";
  }
]
