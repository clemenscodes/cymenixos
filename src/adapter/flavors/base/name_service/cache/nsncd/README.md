# Nsncd

The adapter `nsncd` of the port `flavors.(flavor).base.name_service.cache`, for the interface
`linux` of the kernel: `nsncd` as the service `name_service_cache`, with a log of the same name,
which answers every lookup of names on `/run/nscd/socket`, the socket the glibc of nixpkgs queries
before it loads any module itself, so every program of nixpkgs resolves its names through the
modules of the flavor. It reads the modules the selected adapters offer in the channel
`name_service` of the interface `linux`. The library directory of every module, each once, is the
`LD_LIBRARY_PATH` of the service, so `nsncd` loads each module that `/etc/nsswitch.conf` names;
without a module, the service has no such variable and answers through the files alone.

It offers its realization in the channels of the interface `linux`: the service in `services`, and
the directory `/run/nscd` of its socket, a directory of the generation, in `root`.
