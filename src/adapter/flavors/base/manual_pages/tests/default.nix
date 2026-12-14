{ cymenixos, ... }:
let
  manual_pages = import ../. {
    cymenixos = cymenixos // {
      ports = { };
    };
  };
in
[
  {
    name = "the manual pages are an option of the flavor";
    outcome = manual_pages.adapters.name;
    expectation = "optional";
  }
  {
    name = "replacing the manual pages costs an activation";
    outcome = manual_pages.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the manual pages have no entry and no setting";
    outcome = {
      inherit (manual_pages) entry;
      settings = manual_pages.settings.fields;
    };
    expectation = {
      entry = null;
      settings = { };
    };
  }
]
