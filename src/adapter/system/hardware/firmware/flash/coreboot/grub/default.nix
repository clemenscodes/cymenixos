{ grub2 }:
grub2.overrideAttrs (attributes: {
  pname = "grub-coreboot";
  configureFlags = (attributes.configureFlags or [ ]) ++ [
    "--with-platform=coreboot"
    "--target=i386"
  ];
  doCheck = false;
})
