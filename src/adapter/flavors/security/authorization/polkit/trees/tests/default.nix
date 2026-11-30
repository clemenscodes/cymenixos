{ packages }:
let
  inherit (packages) lib;
  inherit (lib) hasInfix;
  trees = import ../. { inherit lib; };
  public_access = account: permissions: {
    path = "/home/alice/public";
    inherit account permissions;
  };
  text = trees.text [
    (public_access "bob" "rX")
    (public_access "carol" "rwX")
  ];
in
[
  {
    name = "every tree receives the entries of all its accounts at once";
    outcome = hasInfix "place_tree /home/alice/public user:bob:rX,user:carol:rwX" text;
    expectation = true;
  }
  {
    name = "the trees of the previous activation lose their entries first";
    outcome = hasInfix "setfacl --recursive --remove-all" text;
    expectation = true;
  }
  {
    name = "a directory below a tree passes its entries to new files";
    outcome = hasInfix "setfacl --default --modify" text;
    expectation = true;
  }
  {
    name = "the script records the trees it manages";
    outcome = trees.state_file;
    expectation = "/var/lib/cymenixos/file_trees";
  }
]
