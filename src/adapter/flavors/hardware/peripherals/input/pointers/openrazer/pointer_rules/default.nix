{
  stdenvNoCC,
  coreutils,
  util-linux,
  driver_source,
  group_name,
}:
stdenvNoCC.mkDerivation {
  name = "openrazer-rules";
  buildCommand = ''
    mount_program="$out/bin/razer_mount"
    rules_file="$out/lib/udev/rules.d/99-razer.rules"
    install -m 644 -D ${driver_source}/install_files/udev/99-razer.rules "$rules_file"
    install -m 755 -D ${driver_source}/install_files/udev/razer_mount "$mount_program"
    substituteInPlace "$rules_file" \
      --replace-fail razer_mount "$mount_program" \
      --replace-fail plugdev ${group_name}
    substituteInPlace "$mount_program" \
      --replace-fail /usr/bin/logger ${util-linux}/bin/logger \
      --replace-fail chgrp ${coreutils}/bin/chgrp \
      --replace-fail "PATH='/sbin:/bin:/usr/sbin:/usr/bin'" "" \
      --replace-fail plugdev ${group_name}
  '';
}
