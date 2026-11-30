# Privilege elevation

The port `flavors.(flavor).security.privilege_elevation`, an `Option`: how an account acts with the
authority of the machine. Its interface states its `mechanism`, the conditions it enforces, and
its `groups`: `confirmation`, whose members act with the authority of the machine once they
authenticate with the password or a factor, `conjunction`, whose members authenticate with the
password and a factor, and `passage`, whose members act with it at once. The authorization of the flavor
makes every account that has the grant `machine_authority.act` a member of one of them, so no
list of administrators exists beside the grants.
