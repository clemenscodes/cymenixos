# transition_adapter_file_system_standard

The adapter of the port `file_system` over the standard library. It reads what is at a path and
the sorted names of the entries of a directory, and it places an entry. A link is created beside
its path and renamed onto it, so it replaces what is there at once. A file is copied beside its
path, receives its mode, setuid and setgid bits included, then its capabilities where it states
them, and is renamed onto the path; a file whose source is a directory is copied as a tree, with
every link inside followed, every directory at 0755 and every file at 0755 or 0644 by the owner
execution bit of its source, and it replaces the previous tree at once. A directory is created with
its parents and receives its mode, and a real directory that is already there keeps its content.
Where a real directory is at the path of a link or a file, it is removed first. The adapter also
removes whatever is at a path, a link, a file or a whole tree, reads a text, copies a file once,
and writes a text through a temporary file renamed onto its path. It mirrors a directory into
another: every entry of the target that no excluded path names is removed, and every file, link
and directory of the source but the excluded paths is copied, files with their mode and links as
links, so a boot saves the directories of its boot files and restores them; an absent source
empties the target but its excluded paths.

The capabilities of a file are set after its mode, as `setcap` sets them: as the extended
attribute `security.capability`, in revision 2 of the format `vfs_cap_data`, with the flag of the
effective set where it names any capability, through `setxattr` of `rustix`, since the standard
library sets no extended attribute. Setting them needs the capability `cap_setfcap`, which the
activation has as root. Capabilities of a tree are an error.
