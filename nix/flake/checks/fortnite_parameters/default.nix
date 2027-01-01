{
  lib,
  repository_path,
  stdenvNoCC,
}:
let
  inherit (lib) assertMsg concatStringsSep;
  kernel_parameters =
    import (repository_path "modules/gaming/fortnite/kernel-parameters.nix")
      { inherit lib; };
  entry_parameters = [
    "loglevel=4"
    "iommu.passthrough=0"
    "nvidia-drm.modeset=1"
  ];
  parameters =
    machine_parameters:
    kernel_parameters {
      machineParameters = machine_parameters;
      entryParameters = entry_parameters;
      droppedNames = [ "iommu" ];
    };
  cases = {
    own_parameter = {
      machine = [ "pcie_port_pm=off" ];
      expected = [ "pcie_port_pm=off" ] ++ entry_parameters;
    };
    parameter_without_value = {
      machine = [ "nosmt" ];
      expected = [ "nosmt" ] ++ entry_parameters;
    };
    colliding_parameter = {
      machine = [
        "loglevel=0"
        "pcie_port_pm=off"
      ];
      expected = [ "pcie_port_pm=off" ] ++ entry_parameters;
    };
    colliding_spelling = {
      machine = [ "nvidia_drm.modeset=0" ];
      expected = entry_parameters;
    };
    dropped_parameter = {
      machine = [ "iommu=pt" ];
      expected = entry_parameters;
    };
    repeated_parameter = {
      machine = [
        "console=tty0"
        "console=ttyS0"
      ];
      expected = [
        "console=tty0"
        "console=ttyS0"
      ]
      ++ entry_parameters;
    };
  };
  case_report =
    name:
    { machine, expected }:
    let
      result = parameters machine;
    in
    assert assertMsg (
      result == expected
    ) "fortnite_parameters: ${name}: ${concatStringsSep " " result}";
    "echo 'fortnite_parameters: ${name}'";
in
stdenvNoCC.mkDerivation {
  name = "fortnite_parameters";
  dontUnpack = true;
  buildPhase = concatStringsSep "\n" (lib.mapAttrsToList case_report cases);
  installPhase = ''
    touch "$out"
  '';
}
