{ module_system }:
let
  inherit (builtins) stringLength;
  inherit (module_system) record structure type;
  disk = structure "disk" {
    label = structure.field type.text { };
    size = structure.field type.integer { default = 5; };
  };
  controller_settings = structure "controller settings" {
    mode = structure.field type.text { default = "dual"; };
  };
  controller = structure "controller" {
    settings = structure.field controller_settings { default = { }; };
  };
  controller_record =
    value:
    record.text {
      type = controller;
      inherit value;
    };
in
[
  {
    name = "a field at its default is no part of the record";
    outcome =
      record.text {
        type = disk;
        value = {
          label = "main";
        };
      } == record.text {
        type = disk;
        value = {
          label = "main";
          size = 5;
        };
      };
    expectation = true;
  }
  {
    name = "a structure records its name and its significant fields in order";
    outcome = record.text {
      type = disk;
      value = {
        size = 7;
        label = "main";
      };
    };
    expectation = ''"disk"{"label":"main","size":7}'';
  }
  {
    name = "a digest is a SHA-256 in hexadecimal";
    outcome = stringLength (
      record.digest {
        type = disk;
        value = {
          label = "main";
        };
      }
    );
    expectation = 64;
  }
  {
    name = "a nested field at its default is no part of the record either";
    outcome = map controller_record [
      { }
      { settings = { }; }
      { settings.mode = "dual"; }
      { settings.mode = "single"; }
    ];
    expectation = [
      ''"controller"{}''
      ''"controller"{}''
      ''"controller"{}''
      ''"controller"{"settings":"controller settings"{"mode":"single"}}''
    ];
  }
]
