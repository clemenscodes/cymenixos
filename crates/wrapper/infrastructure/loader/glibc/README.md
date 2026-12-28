# wrapper_infrastructure_loader_glibc

The adapter of the port `loader` for the loader of glibc: the names of the variables it removes
from the environment of a program that runs with more privilege than its caller, the list
`UNSECURE_ENVVARS` of glibc 2.44, among them `LD_LIBRARY_PATH`, `LD_PRELOAD`, `GCONV_PATH`,
`LOCPATH`, `TMPDIR` and `TZDIR`.
