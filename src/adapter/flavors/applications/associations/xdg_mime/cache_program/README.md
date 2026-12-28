# Cache program

The program `association-cache`, which the adapter `xdg_mime` offers the root of its flavor as one of
its `program_caches`: the platform runs it with the path of the environment of its programs as its
first argument, once every program is in that environment. Where several programs bring data of the
shared MIME database below `share/mime/packages`, it builds the database over all of them with
`update-mime-database`, and where several programs bring desktop entries below
`share/applications`, it builds the cache of their media types, `mimeinfo.cache`, with
`update-desktop-database`, so every program finds the type of a file and the applications that
open it. A directory that one program alone brings is a link into that program and retains the
database or the cache of that program.
