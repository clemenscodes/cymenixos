# Program

The program of the service of Easy Anti-Cheat Linux v2, `easyanticheat_eos_setup` of version
0.1.7, as Epic offers it on its network of modules, fixed by its hash, since the address always
names the newest version. One program is both the installer of Epic and the service, which it is
once `EAC_MODE_SERVICE=1` is set. The package copies it unchanged to `bin/easyanticheat_eos`: no
step patches or strips it, and its interpreter stays `/lib64/ld-linux-x86-64.so.2`. It links
`libgcc_s.so.1` and `libc.so.6` of the machine and `libsystemd.so.0`, of which it calls
`sd_listen_fds`, `sd_notify` and `sd_is_socket_unix`, which `notification` provides. When Epic
publishes a new version, the hash changes and the build fails until it names the new one.
