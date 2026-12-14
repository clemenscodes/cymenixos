let
  name = "CymenixOSBootNext";
  guid = "6c2f5d1e-8a3b-4c7d-9e2f-1a5b7c9d3e4f";
  directory = "/sys/firmware/efi/efivars";
in
{
  inherit name guid directory;
  file = "${directory}/${name}-${guid}";
}
