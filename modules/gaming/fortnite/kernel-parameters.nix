{lib}: {
  machineParameters,
  entryParameters,
  droppedNames,
}: let
  parameterName = parameter:
    builtins.replaceStrings ["-"] ["_"] (lib.head (lib.splitString "=" parameter));
  excludedNames = map parameterName (entryParameters ++ droppedNames);
  isRetained = parameter: !(lib.elem (parameterName parameter) excludedNames);
in
  lib.filter isRetained machineParameters ++ entryParameters
