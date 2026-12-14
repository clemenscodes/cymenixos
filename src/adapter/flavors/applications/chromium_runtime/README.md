# Chromium runtime

The family `chromium_runtime`: what every program built on Chromium shares, the browsers of the
family of Chromium and the applications of Electron, such as the clients of chat, Visual Studio
Code and Bitwarden. Every adapter that shares it reads it from
`cymenixos.tree.families."flavors/applications/chromium_runtime"`, so the platform knows nothing of
Chromium.

- `arguments`, in `arguments`, the command line of such a program for the display protocol of the
  desktop of its user, with the features it turns on and off.
- `command_line`, in `command_line`, the structure of the command line an application of Electron
  states in its settings: its `arguments` and the `features` of Chromium it turns on and off.
