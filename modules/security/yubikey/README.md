# YubiKey

- `control` can be `required` instead of `sufficient`, and every login then needs the password and a
  touch.
- `yubikey-touch-detector` shows a notification while the key waits for a touch.
- The scripts restart scdaemon after every call of `ykman` and name the key by its serial, because GnuPG
  loses the card otherwise.
