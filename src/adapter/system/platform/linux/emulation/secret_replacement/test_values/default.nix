{
  age,
  openssh,
  openssl,
  rclone,
  sops,
  stdenvNoCC,
  wireguard-tools,
  writeText,
  yq-go,
  keys,
}:
let
  inherit (builtins) concatStringsSep;
  key_list = writeText "test-secret-keys" (
    concatStringsSep "" (map key_line keys)
  );
  pairing_identifier = "00000000-0000-0000-0000-000000000000";
  key_line = record: "${record.key} ${record.name}\n";
in
stdenvNoCC.mkDerivation {
  name = "test-secrets";
  dontUnpack = true;
  nativeBuildInputs = [
    age
    openssh
    openssl
    rclone
    sops
    wireguard-tools
    yq-go
  ];
  buildPhase = ''
    mkdir plain encrypted
    age-keygen --output identity.txt
    recipient=$(age-keygen -y identity.txt)
    ssh-keygen -q -t ed25519 -N "" -C test -f ssh_key
    openssl req -x509 -newkey rsa:2048 -nodes -subj /CN=Sunshine -days 1 \
      -keyout certificate_key.pem -out certificate.pem
    printf '{}\n' > document.yaml
    test_value() {
      case "$1" in
      accounts/*/password) openssl passwd -6 -salt cymenixos test-password | tr --delete '\n' ;;
      unlocking/passphrase) printf '%s' test-passphrase ;;
      network/wifi/*/passphrase) printf '%s' test-wifi-passphrase ;;
      tunnels/*/private_key) wg genkey | tr --delete '\n' ;;
      tunnels/*/preshared_key) wg genpsk | tr --delete '\n' ;;
      remote_shell/host_key | */identity) cat ssh_key ;;
      sunshine/certificate) cat certificate.pem ;;
      sunshine/key) cat certificate_key.pem ;;
      sunshine/state)
        printf '%s' '{"root":{"uniqueid":"${pairing_identifier}","named_devices":[]}}'
        ;;
      rclone/*/encryption_password) rclone obscure test-rclone-password | tr --delete '\n' ;;
      rclone/*/encryption_salt) rclone obscure test-rclone-salt | tr --delete '\n' ;;
      rclone/*/token)
        printf '%s' '{"access_token":"test","refresh_token":"test","expiry":"2026-01-01T00:00:00Z"}'
        ;;
      mullvad/account) printf '%s' 0000000000000000 ;;
      mullvad/device) printf '%s' '"logged_out"' ;;
      nix/access_tokens) printf '%s' '# no access token in the virtual machine' ;;
      *) printf 'test-%s' "$(basename "$1")" ;;
      esac
    }
    while read -r key name; do
      mkdir --parents "plain/$(dirname "$key")" "encrypted/$(dirname "$key")"
      test_value "$name" > "plain/$key"
      age --encrypt --recipient "$recipient" --output "encrypted/$key.age" "plain/$key"
      key_path=$(printf '%s' "$key" | sed 's|/|"]["|g')
      yq --inplace ".[\"$key_path\"] = load_str(\"plain/$key\")" document.yaml
    done < ${key_list}
    sops --encrypt --age "$recipient" --input-type yaml --output-type yaml \
      document.yaml > encrypted_document.yaml
  '';
  installPhase = ''
    install -D --mode 0444 identity.txt "$out/identity.txt"
    cp --recursive plain "$out/plain"
    cp --recursive encrypted "$out/encrypted"
    install -D --mode 0444 encrypted_document.yaml "$out/document.yaml"
  '';
}
