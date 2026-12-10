# Version control

The port `flavors.(flavor).applications.development.version_control`, an `Option`: the system that
keeps the history of the repositories of a person. Its setting `author` states the name and the mail
address that every change of the person records, and none by default, so the system requests them
before the first change. Its setting `signature` states the key that signs every change and every
tag, and none by default, so nothing is signed. It depends on every adapter of `forges` and reads
their credentials, so it requests the credentials of every address of a forge from the program that
forge names.

Below it, `clients.(client)` are the programs that show and change the repositories, and
`forges.(forge)` the clients of the forges that host them.
