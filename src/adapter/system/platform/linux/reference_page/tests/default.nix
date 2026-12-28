{ packages, ... }:
let
  inherit (builtins) all;
  inherit (packages.lib) hasInfix;
  reference_page = import ../. { inherit packages; };
  node = key: description: {
    inherit key description;
    path = [ key ];
    variant = "port";
    cardinality = "One";
    cost = "Scalar";
    settings = [ ];
    collection = [ ];
    adapters = [ ];
  };
  record = [
    (node "bootloader" "The bootloader ends here </script> and goes on.")
    (node "kernel" "The kernel.")
  ];
  page = reference_page record;
  key_presence = item: hasInfix item.key page.text;
in
[
  {
    name = "the page names every key of its record";
    outcome = all key_presence record;
    expectation = true;
  }
  {
    name = "the page retains no placeholder of its record";
    outcome = hasInfix "@reference@" page.text;
    expectation = false;
  }
  {
    name = "no text of a README ends the script of the page";
    outcome = {
      escaped = hasInfix "ends here <\\/script> and" page.text;
      raw = hasInfix "ends here </script> and" page.text;
    };
    expectation = {
      escaped = true;
      raw = false;
    };
  }
]
