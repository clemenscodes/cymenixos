# The program of the checkout

The program `checkout`, which takes the path of a target and the path of a source. Where nothing
exists at the target yet, it creates the parent of the target, copies the source into
`<target>.checkout` beside it, removing what an earlier copy that broke off left there, makes every
file and directory of the copy writable for its owner, and renames the copy to the target, so the
target is never half copied. The copy belongs to whoever runs the program and retains the bits that
make a file executable. A target that exists already, a directory, a file or a link, stays as it
is, and the program prints nothing.

Its output is a terse log line: `checkout: seeded <target> from <source>` once it written a copy,
and `error: checkout: no source <source>` on standard error, with the status 1, where the source
is no directory.
