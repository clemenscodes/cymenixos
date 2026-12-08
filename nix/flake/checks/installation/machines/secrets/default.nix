{
  age,
  sops,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "installation-secrets";
  dontUnpack = true;
  nativeBuildInputs = [
    age
    sops
  ];
  buildPhase = ''
    age-keygen --output machine_key.txt
    machine_recipient=$(age-keygen -y machine_key.txt)
    age-keygen --output card_key.txt
    card_recipient=$(age-keygen -y card_key.txt)
    age --encrypt --recipient "$card_recipient" --output machine_key.age machine_key.txt
    printf 'probe: test-probe-secret\n' > secrets.yaml
    sops --encrypt --age "$machine_recipient" --input-type yaml --output-type yaml \
      secrets.yaml > encrypted.yaml
  '';
  installPhase = ''
    install -D --mode 0444 card_key.txt "$out/card_key.txt"
    install -D --mode 0444 machine_key.age "$out/machine_key.age"
    install -D --mode 0444 encrypted.yaml "$out/secrets.yaml"
  '';
}
