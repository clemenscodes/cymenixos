# Foreign program

A program built as a distribution other than CymenixOS builds it: its interpreter is
`/lib64/ld-linux-x86-64.so.2` and it has no path into the store, so it runs only where the file
hierarchy offers that loader and finds its libraries through `/etc/ld.so.cache`.
