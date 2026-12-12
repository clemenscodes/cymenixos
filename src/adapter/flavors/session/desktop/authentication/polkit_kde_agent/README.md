# Polkit KDE agent

The adapter `polkit_kde_agent` of the role `flavors.(flavor).session.desktop.authentication`: the
authentication agent of KDE for polkit, `polkit-kde-authentication-agent-1`, which shows the
dialog in which the person enters the password whenever polkit requests an authentication for an
action. Its window has the class `org.kde.polkit-kde-authentication-agent-1`, by which a rule of
the desktop of the person may let it float.

It is a start command of the desktop of its user, never a service of the account services. polkit
admits an agent only for the session of the process that registers it, and a service of the
account services runs outside every session of elogind, so the agent would find no session and
end at once. The desktop starts it inside the graphical session instead, where it registers for
exactly that session.

Its interface offers the `passphrase_prompt` of its setting of the same name, `pinentry-qt` by
default, the pinentry that fits the dialogs of KDE, which the agent of the keys of the person
reads as its prompt where its own setting states none.
