{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    head
    match
    ;
  quotation = text: "'${text}'";
  volume_growth = import ../. {
    cymenixos = cymenixos // {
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
  realization = volume_growth.realization {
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
  growth_text = head (head realization.boot).growths;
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
    name = "the growth of a volume offers the channels boot and services";
    outcome = {
      inherit (volume_growth) realizations;
      channels = attrNames realization;
    };
    expectation = {
      realizations = [
        "boot"
        "services"
      ];
      channels = [
        "boot"
        "services"
      ];
    };
  }
]
