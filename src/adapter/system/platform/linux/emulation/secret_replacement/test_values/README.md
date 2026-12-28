# Test values

The part `test_values` of the secret replacement: one test value for every secret of a check, by
its `key`, the path below `/run/secrets` it is written at, from its `name`, in the form its consumer
reads it, since a value that its consumer refuses would end the start with an error. The build
generates a test identity of age, `identity.txt`, a key of SSH and a certificate with its key, and
writes each value to `plain/<key>` and, encrypted for that identity, to `encrypted/<key>.age`:

- the password of an account is a hash of `test-password`, the passphrase of the unlocking is
  `test-passphrase`, the passphrase of a wifi network `test-wifi-passphrase`;
- the private and the preshared key of a tunnel are keys of WireGuard;
- the host key of the remote shell and every identity of SSH is the test key of SSH;
- the certificate and the key of sunshine are the test certificate and its key, and its state an
  empty state of pairing;
- the password and the salt of the encryption of rclone are obscured as rclone reads them, and its
  token has the shape Google issues, with an access token that expired and a refresh token Google
  never issued, so rclone cannot refresh it, as without the network;
- the account of Mullvad is sixteen zeros and its device logged out;
- the access tokens of Nix are a line of comment and no token, since GitHub refuses a request with
  a made-up token where it answers one without a token;
- every other secret is `test-` and the last segment of its name.
