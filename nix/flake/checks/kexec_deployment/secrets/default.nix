{
  age,
  dropbear,
  sops,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "kexec-deployment-secrets";
  dontUnpack = true;
  nativeBuildInputs = [
    age
    dropbear
    sops
  ];
  buildPhase = ''
    age-keygen --output card_key.txt
    card_recipient=$(age-keygen -y card_key.txt)
    dropbearkey -t ed25519 -f endpoint_key > /dev/null
    dropbearkey -y -f endpoint_key | grep ^ssh-ed25519 | cut --delimiter " " --fields 1,2 \
      > endpoint_key.pub
    age --encrypt --recipient "$card_recipient" --output endpoint_key.age endpoint_key
    printf 'probe: test-probe-secret\n' > secrets.yaml
    sops --encrypt --age "$card_recipient" --input-type yaml --output-type yaml \
      secrets.yaml > encrypted.yaml
  '';
  installPhase = ''
    install -D --mode 0444 card_key.txt "$out/card_key.txt"
    install -D --mode 0444 endpoint_key.age "$out/endpoint_key.age"
    install -D --mode 0444 endpoint_key.pub "$out/endpoint_key.pub"
    install -D --mode 0444 encrypted.yaml "$out/secrets.yaml"
  '';
}
