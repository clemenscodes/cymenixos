{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    elemAt
    filter
    match
    map
    parseDrvName
    ;
  inherit (cymenixos) filling type;
  adapter = cymenixos.tree.nodes."flavors/base/shells".adapters.zsh;
  settings = filling {
    type = adapter.settings;
    value = { };
  };
  hierarchy_value =
    program_directories:
    let
      outcome = adapter.implementation {
        inherit settings;
        node = { inherit program_directories; };
      };
    in
    (elemAt outcome.contributions 0).value;
  plain = hierarchy_value [ ];
  directed = hierarchy_value [ "/opt/bin" ];
  file_source =
    value: path:
    let
      matching = filter (file: file.path == path) value.configuration_files;
    in
    (elemAt matching 0).source;
  settings_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
in
[
  {
    name = "zsh uses the package zsh by default";
    outcome = (parseDrvName settings.package.name).name;
    expectation = "zsh";
  }
  {
    name = "a package that is text is no setting of zsh";
    outcome = settings_errors { package = "zsh"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "zsh contributes to the hierarchy alone";
    outcome =
      map (contribution: concatStringsSep "." contribution.receiver.path)
        (adapter.implementation {
          inherit settings;
          node.program_directories = [ ];
        }).contributions;
    expectation = [ "flavors.base.hierarchy" ];
  }
  {
    name = "zsh and the completions of Nix are programs of the hierarchy";
    outcome = map (program: (parseDrvName program.name).name) plain.programs;
    expectation = [
      "zsh"
      "nix-zsh-completions"
    ];
  }
  {
    name = "zsh places its four files below the etc of the flavor";
    outcome = map (file: file.path) plain.configuration_files;
    expectation = [
      "/etc/zshenv"
      "/etc/zprofile"
      "/etc/zshrc"
      "/etc/zinputrc"
    ];
  }
  {
    name = "the file zprofile is the file of the foreign code";
    outcome = match "[a-z0-9]+-zprofile" (
      baseNameOf (file_source plain "/etc/zprofile")
    );
    expectation = [ ];
  }
  {
    name = "a program directory changes the file zshenv";
    outcome = file_source plain "/etc/zshenv" == file_source directed "/etc/zshenv";
    expectation = false;
  }
  {
    name = "a program directory leaves the file zshrc as it is";
    outcome = file_source plain "/etc/zshrc" == file_source directed "/etc/zshrc";
    expectation = true;
  }
]
