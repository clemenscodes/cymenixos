{ cymenixos, ... }:
let
  inherit (cymenixos.packages) lib;
  inherit (builtins) filter length;
  inherit (lib) hasInfix splitString;
  text_lines = splitString "\n" text;
  find_presence = line: hasInfix "find -P" line;
  prune_presence = line: hasInfix ''! -user "$owner" -prune -o'' line;
  trees = import ../. { inherit lib; };
  public_access = account: permissions: {
    path = "/home/alice/public";
    owner = "alice";
    inherit account permissions;
  };
  text = trees.text [
    (public_access "bob" "rX")
    (public_access "carol" "rwX")
    {
      path = "/srv/shared";
      owner = "root";
      account = "bob";
      permissions = "rX";
    }
  ];
in
[
  {
    name = "every tree receives the entries of all its accounts at once";
    outcome = hasInfix "location_tree alice /home/alice/public user:bob:rX,user:carol:rwX" text;
    expectation = true;
  }
  {
    name = "the trees of the previous activation lose their entries first";
    outcome = hasInfix "-exec setfacl --physical --remove-all" text;
    expectation = true;
  }
  {
    name = "a directory below a tree passes its entries to new files";
    outcome = hasInfix "setfacl --physical --default --modify" text;
    expectation = true;
  }
  {
    name = "the script follows no link, so an account never points it elsewhere";
    outcome = map (command: hasInfix command text) [
      "-exec setfacl --physical --modify"
      "-type d -exec setfacl --physical --default --modify"
      "find -P \"$tree\""
    ];
    expectation = [
      true
      true
      true
    ];
  }
  {
    name =
      "the script acts on a tree with the rights of its owner, so root "
      + "resolves no link of an account and a tree of the machine stays root's";
    outcome = map (command: hasInfix command text) [
      "location_tree root /srv/shared user:bob:rX"
      ''setpriv --reuid "$owner" --regid "$owner" --init-groups -- "$@"''
      ''assume_owner "$owner" test -e "$tree"''
      ''printf '%s %s\n' "$owner" "$tree" >> "$next_file"''
      "while IFS=' ' read -r owner tree; do"
    ];
    expectation = [
      true
      true
      true
      true
      true
    ];
  }
  {
    name =
      "the owner changes only the entries she owns and skips every other, "
      + "so a file of bob in her tree never breaks the activation";
    outcome = {
      skips = map (command: hasInfix command text) [
        ''find -P "$tree" ! -user "$owner" -prune -o \''
        "--recursive"
      ];
      finds = length (filter find_presence text_lines);
      pruned_finds = length (filter prune_presence text_lines);
    };
    expectation = {
      skips = [
        true
        false
      ];
      finds = 3;
      pruned_finds = 3;
    };
  }
  {
    name = "the script records the trees it manages";
    outcome = trees.state_file;
    expectation = "/var/lib/cymenixos/file_trees";
  }
]
