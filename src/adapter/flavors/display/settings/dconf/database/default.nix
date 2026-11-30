{
  dconf,
  stdenvNoCC,
  keyfile,
}:
stdenvNoCC.mkDerivation {
  name = "dconf-database";
  nativeBuildInputs = [ dconf ];
  inherit keyfile;
  passAsFile = [ "keyfile" ];
  buildCommand = ''
    mkdir keyfiles
    cp "$keyfilePath" keyfiles/defaults
    dconf compile "$out" keyfiles
  '';
}
