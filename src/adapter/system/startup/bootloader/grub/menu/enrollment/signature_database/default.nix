{
  stdenvNoCC,
  certificate_list,
  digest_list,
}:
stdenvNoCC.mkDerivation {
  name = "db.esl";
  buildCommand = ''
    cat ${certificate_list} ${digest_list} > "$out"
  '';
}
