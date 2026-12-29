{
  openssl,
  runCommand,
}:
runCommand "fortnite-secure-boot-certificates" {nativeBuildInputs = [openssl];} ''
  mkdir "$out"
  for certificate in ${./certificates}/*.pem; do
    openssl x509 -in "$certificate" -outform DER -out "$out/$(basename "$certificate" .pem).cer"
  done
''
