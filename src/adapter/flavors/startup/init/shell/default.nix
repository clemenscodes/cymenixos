{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) field_values;
  inherit (builtins) head length;
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    type
    ;
  inherit (packages) busybox writeShellApplication;
  announcement = "cymenixos: the shell of the console";
  console_program = writeShellApplication {
    name = "console-shell";
    runtimeInputs = [ busybox ];
    text = ''
      mountpoint -q /proc || mount -t proc proc /proc
      mountpoint -q /sys || mount -t sysfs sysfs /sys
      mountpoint -q /dev || mount -t devtmpfs devtmpfs /dev
      echo "${announcement}" > /dev/console
      while true; do
        shell_status=0
        setsid cttyhack sh || shell_status=$?
        if [ "$shell_status" != 0 ]; then
          echo "console-shell: shell ended with status $shell_status" > /dev/console
        fi
      done
    '';
  };
  service_error =
    services:
    error.mismatch.type {
      path = [ "adapter" ];
      expectation = "no service and no invocation, since the shell of the console runs none";
      finding = "${toString (length services)} services and invocations";
    };
in
adapter {
  port = ports.flavors.startup.init;
  name = "shell";
  kernel_interfaces = [ "linux" ];
  dependencies = {
    userland = type.adapter ports.flavors.base.userland;
    realizations = {
      services = type.realizations "services" channels.services;
      root = type.realizations "root" channels.root;
      userland = type.realizations "userland" channels.userland;
      bootloader = type.realizations "bootloader" channels.bootloader;
      home = type.realizations "home" channels.home;
    };
  };
  implementation =
    { dependencies, entries, ... }:
    let
      userland = (head dependencies.realizations.userland).value;
      receptions = cymenixos.linux.offer_values dependencies.realizations.services;
      services =
        field_values [ "services" ] receptions
        ++ field_values [ "phases" "start" ] receptions;
      program = "${console_program}/bin/console-shell";
      root = cymenixos.linux.root_composition.root {
        offers = dependencies.realizations.root;
        inherit userland;
        bootloader_offers = dependencies.realizations.bootloader;
        home_offers = dependencies.realizations.home;
        init_program = program;
        inherit (entries) flavor;
      };
    in
    {
      interface = {
        inherit program;
        kernel_restart_probe = null;
        generation_entries = root.entries;
      };
      errors =
        root.errors ++ (if services == [ ] then [ ] else [ (service_error services) ]);
    };
}
