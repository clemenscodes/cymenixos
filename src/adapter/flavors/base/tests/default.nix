{ cymenixos, ... }:
let
  inherit (cymenixos) filling;
  shells = import ../shells { inherit cymenixos; };
  userspace_file_systems = import ../userspace_file_systems {
    inherit cymenixos;
  };
  shell_settings = filling {
    type = shells.settings;
    value = { };
  };
  file_system_settings = filling {
    type = userspace_file_systems.settings;
    value = { };
  };
in
[
  {
    name = "every login shell of a flavor is an entry with its adapter";
    outcome = shells.entry;
    expectation = "shell";
  }
  {
    name = "a login shell puts no directory in front of its path by default";
    outcome = shell_settings.program_directories;
    expectation = [ ];
  }
  {
    name = "a mount in userspace stays with its account by default";
    outcome = file_system_settings.mount_sharing;
    expectation = "account";
  }
]
