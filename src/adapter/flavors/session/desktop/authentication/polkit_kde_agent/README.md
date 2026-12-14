# Polkit KDE agent

The adapter `polkit_kde_agent` of the role `flavors.(flavor).session.desktop.authentication`: the
authentication agent of KDE for polkit, `polkit-kde-authentication-agent-1`, which shows the
dialog in which the account enters the password whenever polkit requests an authentication for an
action. Its window has the class `org.kde.polkit-kde-authentication-agent-1`, by which a rule of
the desktop of the account may let it float.

It is a start command of the desktop of its user, the `agent` of its interface, which the desktop
starts, never a service of the account services. polkit
admits an agent only for the session of the process that registers it, and a service of the
account services runs outside every session of elogind, so the agent would find no session and
end at once. The desktop starts it inside the graphical session instead, where it registers for
exactly that session.

It names no dependency on the authorization of the flavor,
`flavors.(flavor).security.authorization`, which polkit is: the desktop reads its start command
and offers realizations to the authorization, so such a dependency would form a cycle, and every desktop
already requires the authorization through the grants it needs. It declares no settings and offers
nothing through its interface.
