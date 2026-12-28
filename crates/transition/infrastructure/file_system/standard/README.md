# transition_infrastructure_file_system_standard

The adapter of the port `file_system` over the standard library. It reads what is at a path and
the sorted names of the entries of a directory, and it writes an entry. A link is created beside
its path and renamed onto it, so it replaces what is there at once. A link whose target is in
`/nix/store` is written as a copy instead, since nothing in the hierarchy points into the store: a
file becomes a file the owner may write, 0755 or 0644 by the owner execution bit of its source,
with the time of change of its source, and a directory becomes a tree as a file of a directory
does. A copy whose size, mode and time of change still match its source is left as it is, and any
other copy is written again, so every creation brings an edited copy back to its source. A file is copied beside its
path, receives its capabilities where it states them, then its mode, setuid and setgid bits
included, and is renamed onto the path; where any of these steps fails, the copy beside the path
is removed, so no privileged copy stays behind. A file whose source is a directory is copied as a
tree, every name byte for byte, with every link inside followed, so the tree is a copy root can
own, but a link whose target is absent or a directory above it as a link with its own target, so a
broken link fails nothing and a link to an ancestor never recurses, every directory at 0755 and
every file at 0755 or 0644 by the owner execution bit of its source, and it replaces
the previous tree at once. A directory is created with its parents and receives its mode, and a
real directory that is already there retains its content. Where a real directory is at the path of a
link or a file, it is removed first. The adapter also removes whatever is at a path, a link, a file
or a whole tree, reads a text, copies a file once, and writes a text through a temporary file
renamed onto its path. It mirrors a directory into another: every entry of the target that no
excluded path names is removed, and every file, link and directory of the source but the excluded
paths is copied, files with their mode and links as links, so a boot saves the directories of its
boot files and restores them; an absent source empties the target but its excluded paths.

The capabilities of a file are set before its mode, as the extended attribute
`security.capability`, in revision 2 of the format `vfs_cap_data`, with the flag of the effective
set where it names any capability, through `setxattr` of `rustix`, since the standard library sets
no extended attribute; a change of the mode retains that attribute. Setting them needs the capability
`cap_setfcap`, which the activation has as root. Capabilities of a tree are an error.
