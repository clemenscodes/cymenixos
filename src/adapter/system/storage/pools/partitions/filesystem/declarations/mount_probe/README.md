# Mount probe

The probe of a mounted file system, which every declaration of this family offers in the channel
`probes` of the interface `linux` about the file system it declares: the program `mount-probe`
finds the mount point mounted with the format of the file system, from the source it names where
the declaration states one, such as the dataset of ZFS, and owned by the owner the configuration
states, and prints one `probe:` line that names what differs otherwise. A file system without a
mount point offers no probe. Where an overlay
covers the mount point, such as the tree of a flavor over the root, the probe follows the overlay to
the mount of its upper layer and finds the format and the source there, since every write below
the mount point reaches that file system.
