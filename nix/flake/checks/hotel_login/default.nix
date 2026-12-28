{
  emulation,
  packages,
  platform,
  course,
}:
let
  inherit (packages)
    bubblewrap
    coreutils
    curl
    dnsmasq
    findutils
    getent
    hostapd
    iproute2
    iw
    kmod
    lib
    mullvad
    networkmanager
    nftables
    openssl
    python3
    runCommand
    symlinkJoin
    makeWrapper
    writeShellApplication
    ;
  inherit (builtins) readFile;
  inherit (lib) recursiveUpdate;
  certificate =
    runCommand "hotel-certificate" { nativeBuildInputs = [ openssl ]; }
      ''
        mkdir "$out"
        openssl req -x509 -newkey rsa:2048 -nodes -subj /CN=secure.11os.com -days 36500 \
          -addext subjectAltName=DNS:secure.11os.com \
          -keyout "$out/key.pem" -out "$out/certificate.pem"
      '';
  replaceable_mullvad = mullvad.overrideAttrs (previous: {
    cargoBuildFeatures = (previous.cargoBuildFeatures or [ ]) ++ [
      "mullvad-daemon/api-override"
    ];
    doCheck = false;
  });
  hotel_mullvad = symlinkJoin {
    name = "hotel-mullvad";
    paths = [ replaceable_mullvad ];
    nativeBuildInputs = [ makeWrapper ];
    postBuild = ''
      wrapProgram "$out/bin/mullvad-daemon" \
        --set MULLVAD_API_ADDR 203.0.113.10:443 \
        --set MULLVAD_API_HOST api.mullvad.net \
        --set MULLVAD_API_DISABLE_TLS 1
    '';
  };
  hotel = writeShellApplication {
    name = "hotel";
    runtimeInputs = [
      coreutils
      dnsmasq
      findutils
      hostapd
      iproute2
      iw
      kmod
      nftables
      python3
    ];
    runtimeEnv = {
      HOTEL_RULES = ./hotel.nft;
      HOTEL_SERVER = ./hotel_server.py;
      HOTEL_CERTIFICATE = certificate;
    };
    text = readFile ./hotel.sh;
  };
  guest = writeShellApplication {
    name = "guest";
    runtimeInputs = [
      bubblewrap
      coreutils
      curl
      getent
      hotel_mullvad
      networkmanager
      nftables
    ];
    runtimeEnv = {
      HOTEL_CERTIFICATE = certificate;
      HOTEL_COURSE = course;
    };
    text = ''
      PATH=/usr/bin:$PATH
      ${readFile ./guest.sh}
    '';
  };
  program_invocation = program: {
    program = lib.getExe program;
  };
  flavor = recursiveUpdate emulation.console_flavor {
    base.name_service.cache.adapter = "nsncd";
    services = {
      message_bus.adapter = "dbus";
      programs = {
        hotel = {
          adapter = "shell";
          output = "console";
          handoff = program_invocation hotel;
        };
        guest = {
          adapter = "shell";
          output = "console";
          invocations = [ (program_invocation guest) ];
          handoff = emulation.power_off_invocation;
        };
      };
    };
    security.authorization.adapter = "polkit";
    session.login.adapter = "elogind";
    network = {
      connection = {
        adapter = "networkmanager";
        managed_device_kinds = [ "wifi" ];
      };
      names.resolution = {
        adapter = "openresolv";
        nameservers = [
          "1.1.1.1"
          "8.8.4.4"
          "194.242.2.2"
        ];
      };
      virtual_private_network = {
        adapter = "mullvad";
        local_network.access = true;
        connection.automation = true;
        adapters.mullvad = {
          package = hotel_mullvad;
          account_identifier = ./account.age;
          lockdown = true;
          reconnection.pause.milliseconds = 100;
        };
      };
    };
  };
  configuration = {
    inherit (emulation) system;
    flavors = {
      default_flavor = "hotel";
      hotel = flavor;
    };
  };
  inherit (emulation.secret_replacement { inherit configuration; }) replacement;
in
emulation.gate {
  name = "hotel_login_${course}";
  machine = platform.machine (replacement configuration);
  boot_source = "kernel";
  report_tag = "hotel";
  memory = "2048";
  probe_bound_seconds = 400;
  boot_report = "cymenixos: activated flavor hotel";
  error_reports = [ "error: hotel: " ];
  success_report = "guest: every expectation of the ${course} is met";
}
