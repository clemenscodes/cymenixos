{ pkgsStatic, early_program }:
{
  busybox = early_program "busybox" "${pkgsStatic.busybox}/bin/busybox";
  kexec = early_program "kexec" "${pkgsStatic.kexec-tools}/bin/kexec";
}
