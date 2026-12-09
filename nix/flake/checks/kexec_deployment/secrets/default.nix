{
  age,
  openssh,
  sops,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "kexec-deployment-secrets";
  dontUnpack = true;
  nativeBuildInputs = [
    age
    openssh
    sops
  ];
  buildPhase = ''
    age-keygen --output card_key.txt
    card_recipient=$(age-keygen -y card_key.txt)
    ssh-keygen -q -t ed25519 -N "" -C "" -f endpoint_key
    cut --delimiter " " --fields 1,2 endpoint_key.pub > endpoint_key.public
    age --encrypt --recipient "$card_recipient" --output endpoint_key.age endpoint_key
    printf 'probe: test-probe-secret\n' > secrets.yaml
    sops --encrypt --age "$card_recipient" --input-type yaml --output-type yaml \
      secrets.yaml > encrypted.yaml
  '';
  installPhase = ''
    install -D --mode 0444 card_key.txt "$out/card_key.txt"
    install -D --mode 0444 endpoint_key.age "$out/endpoint_key.age"
    install -D --mode 0444 endpoint_key.public "$out/endpoint_key.pub"
    install -D --mode 0444 encrypted.yaml "$out/secrets.yaml"
  '';
}
