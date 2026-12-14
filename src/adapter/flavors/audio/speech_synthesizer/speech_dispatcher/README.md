# Speech dispatcher

The adapter `speech_dispatcher` of the port `flavors.(flavor).audio.speech_synthesizer`: Speech
Dispatcher, the package of its settings. It offers its realization in the channels `root` and
`account_services` of the interface linux: the program, with its configuration, the tree of its
package, below `/etc/speech-dispatcher`, and its service. It runs as the service
`speech_dispatcher` of every account, in the foreground and without a time bound (`--run-single --timeout 0`), and
listens on `$XDG_RUNTIME_DIR/speech-dispatcher/speechd.sock`, where its clients find it. The
service starts with the services of the account, since the service manager of an account starts
no service through a socket.
