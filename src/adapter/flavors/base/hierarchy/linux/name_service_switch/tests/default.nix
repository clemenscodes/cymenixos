{ cymenixos, ... }:
let
  inherit (builtins)
    filter
    isString
    match
    split
    ;
  name_service_switch = import ../. { inherit (cymenixos.packages.lib) unique; };
  host_line = line: isString line && match "hosts: .*" line != null;
  host_lines =
    sources: filter host_line (split "\n" (name_service_switch sources));
in
[
  {
    name = "the hosts of the machine come before every received source";
    outcome = host_lines [
      "mdns4_minimal [NOTFOUND=return]"
      "mdns4_minimal [NOTFOUND=return]"
    ];
    expectation = [ "hosts: files mdns4_minimal [NOTFOUND=return] dns" ];
  }
  {
    name = "without a received source the hosts query the files and the names";
    outcome = host_lines [ ];
    expectation = [ "hosts: files dns" ];
  }
]
