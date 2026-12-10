{ lib, writeShellApplication }:
let
  inherit (lib) escapeShellArg;
in
passphrase:
writeShellApplication {
  name = "test-pinentry";
  text = ''
    test_passphrase=${escapeShellArg passphrase}
    echo "OK test pinentry"
    while IFS= read -r request_line; do
      if [ "$request_line" = "GETPIN" ]; then
        printf 'D %s\nOK\n' "$test_passphrase"
      elif [ "$request_line" = "BYE" ]; then
        echo "OK"
        exit 0
      else
        echo "OK"
      fi
    done
  '';
}
