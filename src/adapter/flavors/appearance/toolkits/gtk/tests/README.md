# The cases of GTK

Every case calls the implementation of `gtk` with a theme, a cursor and a font, or without them,
with a message bus whose private bus is a program of its own, or without a message bus, and reads
its realization in the channel `home`, the paths of its files and links, the variables of the
session and the invocations of the activation, and compares the outcome with its expectation.

No case reads a file that a build produced, so the cases evaluate without building anything. A
case states the text it expects in a file, and compares the path in the store that the adapter
names with the path of `writeText` of that text, which is the same exactly when the text is the
same. The style is the template of `foreign_code/gtk.css` filled with the palette, and the case
reads its colors from that text.
