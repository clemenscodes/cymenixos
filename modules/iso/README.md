# ISO images

`make-iso9660-image.nix` and `make-squashfs.nix` follow the files of the same names in nixpkgs.

- `contents` is a list of `{ source, target }`, and `storeContents` a list of `{ object, symlink }`,
  whose closure goes into the store of the image. `squashfsContents` is the same as a compressed
  `/nix-store.squashfs`.
- `bootImage` and `efiBootImage` are paths inside of the image, `isohybridMbrImage` one outside of it.
- For zstd, `comp` is for example `zstd -Xcompression-level 6`.
- The squashfs contains a list of the closures for `nix-store --load-db`.
- The number of processors is limited, because xz fails with 64 of them on i686.
