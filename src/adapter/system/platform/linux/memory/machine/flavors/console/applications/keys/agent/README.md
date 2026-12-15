# Agent

The agent of keys of the flavor `console` of the system in memory: `gnupg`, which hands the command
`cymenixos` of the system its `card_pinentry` as `PINENTRY_PROGRAM`. A request of a card on this
machine, such as the FIDO2 PIN that the deployment asks of a key plugged in here, reaches the agent
of GnuPG that the deployment forwards from its client and names in `CARD_AGENT_SOCKET`, so the PIN
is typed where the deployment runs.
