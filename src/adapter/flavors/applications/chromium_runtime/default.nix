{ cymenixos, ... }:
cymenixos.family {
  arguments = import ./arguments { inherit (cymenixos) packages; };
  command_line = import ./command_line { inherit cymenixos; };
}
