{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep head match;
  ports = {
    system.startup.bootloader.key = "system.startup.bootloader";
    flavors.startup.init.key = "flavors.(flavor).startup.init";
  };
  quotation = text: "'${text}'";
  volume_growth = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages = {
        coreutils = "/coreutils";
        util-linux = "/util-linux";
        lib = {
          escapeShellArg = quotation;
          escapeShellArgs = arguments: concatStringsSep " " (map quotation arguments);
        };
        writeShellApplication = program: "/${program.name}\n${program.text}";
      };
    };
  };
  contributions = volume_growth.contributions {
    name = "system-disk-files";
    layers = [
      {
        tool = "/lvm-volume-extension";
        arguments = [
          "/dev/mapper/system-files"
          "1G"
        ];
      }
      {
        tool = "/luks-growth";
        arguments = [ "system-disk-files" ];
      }
      {
        tool = "/ext4-growth";
        arguments = [ "/dev/mapper/system-disk-files" ];
      }
    ];
    sources = [ "/dev/mapper/system-disk-files" ];
    reserve = "1G";
    measure.device = "/dev/mapper/system-disk-files";
  };
  growth_text = head (head contributions).value.growths;
  chain_presence = pattern: match pattern growth_text != null;
in
[
  {
    name = "the chain extends the volume only where no record states that a layer above it lags";
    outcome = chain_presence (
      ".*record='/run/cymenixos/volume_growth/system-disk-files'\n"
      + "if [[] ! -e \"[$]record\" []]; then\n"
      + "  if '/lvm-volume-extension' '/dev/mapper/system-files' '1G'; then\n"
      + ".*  install -D --mode=0600 /dev/null \"[$]record\"\n"
      + "fi\n.*"
    );
    expectation = true;
  }
  {
    name = "the chain removes the record only once every layer above the volume grew";
    outcome = chain_presence (
      ".*fi\n'/luks-growth' 'system-disk-files'\n"
      + "'/ext4-growth' '/dev/mapper/system-disk-files'\n"
      + "rm \"[$]record\"\n.*"
    );
    expectation = true;
  }
  {
    name = "the growth of a volume reaches the bootloader and the init";
    outcome = map (contribution: contribution.receiver.key) contributions;
    expectation = [
      "system.startup.bootloader"
      "flavors.(flavor).startup.init"
    ];
  }
]
