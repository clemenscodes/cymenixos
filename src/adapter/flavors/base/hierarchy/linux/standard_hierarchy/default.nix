{ cymenixos }:
let
  inherit (cymenixos.packages) glibc_loader iana-etc writeText;
  root_directories = [
    "/etc"
    "/usr"
    "/home"
    "/opt"
    "/srv"
    "/mnt"
    "/media"
    "/var"
    "/var/lib"
    "/var/cache"
    "/var/log"
    "/var/spool"
    "/usr/local"
  ];
  local_directories = [
    "bin"
    "etc"
    "games"
    "include"
    "lib"
    "man"
    "sbin"
    "share"
    "src"
  ];
  local_directory = directory: "/usr/local/${directory}";
  local_public_directories = map local_directory local_directories;
in
{
  programs = [
    glibc_loader.out
    glibc_loader.bin
  ];
  data_files = [
    {
      path = "/etc/services";
      source = "${iana-etc}/etc/services";
    }
    {
      path = "/etc/protocols";
      source = "${iana-etc}/etc/protocols";
    }
    {
      path = "/etc/rpc";
      source = "${glibc_loader.out}/etc/rpc";
    }
    {
      path = "/etc/host.conf";
      source = "${writeText "host.conf" "multi on\n"}";
    }
    {
      path = "/etc/netgroup";
      source = "${writeText "netgroup" ""}";
    }
  ];
  release_files = [
    {
      path = "/etc/os-release";
      source = "${writeText "os-release" ''
        NAME=CymenixOS
        ID=cymenixos
        PRETTY_NAME="CymenixOS"
        HOME_URL="https://github.com/clemenscodes/cymenixos"
      ''}";
    }
    {
      path = "/etc/lsb-release";
      source = "${writeText "lsb-release" ''
        DISTRIB_ID=cymenixos
        DISTRIB_DESCRIPTION="CymenixOS"
      ''}";
    }
  ];
  program_directories = [
    "bin"
    "lib"
    "lib32"
    "libexec"
    "share"
    "include"
  ];
  public_directories = root_directories ++ local_public_directories;
  links = [
    {
      path = "/bin";
      target = "usr/bin";
    }
    {
      path = "/sbin";
      target = "usr/bin";
    }
    {
      path = "/lib";
      target = "usr/lib";
    }
    {
      path = "/lib64";
      target = "usr/lib";
    }
    {
      path = "/usr/sbin";
      target = "bin";
    }
    {
      path = "/usr/lib64";
      target = "lib";
    }
    {
      path = "/var/run";
      target = "/run";
    }
    {
      path = "/var/lock";
      target = "/run/lock";
    }
    {
      path = "/etc/mtab";
      target = "../proc/self/mounts";
    }
  ];
}
