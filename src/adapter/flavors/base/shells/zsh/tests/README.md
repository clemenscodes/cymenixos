# The cases of zsh

Every case fills the settings of the adapter or calls its implementation for a node with and
without program directories, and compares the receiver, the programs and the files it contributes
with its expectation. A program directory changes the environment file and no other file.
A declared history reaches the file `zshrc`, and zsh keeps its own history by default.
The prompt of the flavor reaches the file `zshrc`, and without it, or declined, zsh keeps the
prompt `suse`.
