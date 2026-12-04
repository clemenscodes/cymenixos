{ cymenixos, ... }:
let
  inherit (builtins) match;
  coreboot =
    cymenixos.tree.nodes."system/hardware/firmware/flash".adapters.coreboot;
  writer =
    (coreboot.implementation {
      node = {
        payload_name = "img/grub2";
        rescue = {
          authorized_keys = [ "ssh-ed25519 AAAA owner" ];
          port = 22;
        };
        signature = {
          public_keys = [ "/keys/card.gpg" ];
          signer = "0123ABCD";
        };
        menu = {
          superuser = "owner";
          password_hash = "grub.pbkdf2.sha512.10000.AA.BB";
        };
      };
    }).interface.writer;
  text_presence = pattern: match ".*${pattern}.*" writer.text != null;
in
[
  {
    name = "the writer embeds the keys of the cards and replaces the payload it names";
    outcome = map text_presence [
      "--pubkey /keys/card.gpg"
      "add-payload -f \"\\$work/grub.elf\" -n img/grub2"
      "--local-user 0123ABCD --detach-sign"
      "rescue/initramfs.sig"
    ];
    expectation = [
      true
      true
      true
      true
    ];
  }
]
