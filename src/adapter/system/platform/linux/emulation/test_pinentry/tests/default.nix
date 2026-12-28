{ packages, ... }:
let
  inherit (builtins) match;
  test_pinentry = packages.callPackage ../. { } "correct horse";
  program_text = test_pinentry.text;
in
[
  {
    name = "the test pinentry is the program test-pinentry";
    outcome = test_pinentry.meta.mainProgram;
    expectation = "test-pinentry";
  }
  {
    name = "the test pinentry answers every request of a PIN with its passphrase";
    outcome =
      match ''.*GETPIN.*printf 'D %s\\nOK\\n' "\$test_passphrase".*'' program_text
      != null;
    expectation = true;
  }
  {
    name = "the test pinentry retains the passphrase it receives";
    outcome = match ".*test_passphrase='correct horse'.*" program_text != null;
    expectation = true;
  }
]
