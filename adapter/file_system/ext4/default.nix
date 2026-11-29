{
  core,
  packages,
  ...
}: let
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
in
  adapter {
    port = core.storage.ports.file_system;
    name = "ext4";
    receivers = [core.startup.ports.initramfs core.generation.ports.generation];
    implementation = {settings, ...}: let
      device = "LABEL=${settings.label}";
      retry = {
        interval_milliseconds = 250;
        time_bound_milliseconds = 15000;
      };
    in {
      contributions =
        if settings.mount_point == "/"
        then [
          (contribution core.startup.ports.initramfs {
            modules = ["ext4"];
            steps = [
              (process.step "root" (process.invocation "${packages.util-linux}/bin/mount" ["-t" "ext4" device "/mnt-root"]) {
                predecessors = ["devices" "processes" "modules"];
                inherit retry;
              })
            ];
          })
        ]
        else [
          (contribution core.generation.ports.generation {
            steps = [
              (process.step "mount ${settings.mount_point}" (process.invocation "${packages.util-linux}/bin/mount" ["--mkdir" "-t" "ext4" device settings.mount_point]) {
                predecessors = ["activation"];
                inherit retry;
              })
            ];
          })
        ];
    };
  }
