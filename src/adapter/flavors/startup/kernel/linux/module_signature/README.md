# Module signature

The tree of the modules of a kernel, signed anew with one key of RSA. The build creates the key and
its certificate with OpenSSL from `key_configuration.cnf`, the configuration the kernel uses for
the key it generates itself, removes the signature at the end of every module, which the kernel of
nixpkgs derives from the module alone, signs every module with the key through `sign-file` of the
kernel and the hash SHA-512, which its configuration names, and compresses it again with xz as the
kernel did. The certificate becomes `modules.cer` of the tree, which `rebuildImage` inserts into
the image, and the key is deleted before the build ends, so nothing can sign a module for that
kernel afterwards. Every build has a key of its own, so the tree differs from one build to the
next.
