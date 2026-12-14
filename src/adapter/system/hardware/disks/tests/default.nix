{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  disks = import ../. { inherit cymenixos; };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = disks.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a disk is an entry of any number of the machine without an adapter";
    outcome = {
      inherit (disks) entry;
      cardinality = disks.adapters.name;
      cost = disks.adapter_cost.name;
      markers = map (marker: marker.name) disks.markers;
    };
    expectation = {
      entry = "disk";
      cardinality = "multiple";
      cost = "installation";
      markers = [ cymenixos.authority.machine_marker.name ];
    };
  }
  {
    name = "a disk states its serial and no namespace unless it states one";
    outcome = filling {
      type = disks.settings;
      value.serial = "S6B0NL0W000001";
    };
    expectation = {
      serial = "S6B0NL0W000001";
      namespace = null;
      bus = "sata";
    };
  }
  {
    name = "a disk of an NVMe controller with its namespace conforms";
    outcome = errors {
      serial = "S6B0NL0W000001";
      namespace = 2;
    };
    expectation = [ ];
  }
  {
    name = "a disk without its serial misses a field";
    outcome = errors { namespace = 1; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a namespace that is a text is a type mismatch";
    outcome = errors {
      serial = "S6B0NL0W000001";
      namespace = "first";
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the path of a device is no setting of a disk";
    outcome = errors {
      serial = "S6B0NL0W000001";
      device = "/dev/nvme0n1";
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "a change of the serial of a disk needs an installation";
    outcome = disks.settings.fields.serial.cost.name;
    expectation = "installation";
  }
  {
    name = "a disk states its bus, and a bus the port does not name is refused";
    outcome = map errors [
      {
        serial = "S6B0NL0W000001";
        bus = "virtio";
      }
      {
        serial = "S6B0NL0W000001";
        bus = "scsi";
      }
    ];
    expectation = [
      [ ]
      [ "type_mismatch" ]
    ];
  }
]
