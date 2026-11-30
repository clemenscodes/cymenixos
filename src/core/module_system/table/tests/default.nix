{ module_system }:
let
  inherit (module_system) table;
  disks = [
    {
      role = "system";
      size = 8;
    }
    {
      role = "data";
      size = 16;
    }
  ];
  role = disk: disk.role;
  size = disk: disk.size;
  label = name: "disk ${name}";

in
[
  {
    name = "a table yields the value of every element under its name";
    outcome = table role size disks;
    expectation = {
      system = 8;
      data = 16;
    };
  }
  {
    name = "a table of names yields a value for every name";
    outcome = table table.identity label [
      "system"
      "data"
    ];
    expectation = {
      system = "disk system";
      data = "disk data";
    };
  }
  {
    name = "the first element of a name stays";
    outcome = table role size (
      disks
      ++ [
        {
          role = "system";
          size = 32;
        }
      ]
    );
    expectation = {
      system = 8;
      data = 16;
    };
  }
  {
    name = "the identity yields its argument";
    outcome = table.identity "system";
    expectation = "system";
  }
  {
    name = "named values pair every name with the value of its position";
    outcome = table.named_values [ "system" "data" ] [ 8 16 ];
    expectation = {
      system = 8;
      data = 16;
    };
  }
  {
    name = "the item of a path is keyed by the path as JSON";
    outcome = table.item_key (
      table.path_item [
        "disks"
        0
      ]
    );
    expectation = ''["disks",0]'';
  }
]
