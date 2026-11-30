{
  stdenvNoCC,
  transition_program,
}:
{
  name,
  program,
}:
stdenvNoCC.mkDerivation {
  name = "capability-wrapper-${name}";
  dontUnpack = true;
  dontFixup = true;
  buildPhase = ''
    cat "${transition_program}/bin/cymenixos-wrapper" > wrapper
    printf '\ncymenixos-wrapper-target %s\n' "${program}" >> wrapper
  '';
  installPhase = ''
    install --mode=0755 wrapper "$out"
  '';
}
