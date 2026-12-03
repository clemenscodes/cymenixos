# Privilege elevation

The port `flavors.(flavor).security.privilege_elevation`, an `Option`: how an account acts with the
authority of the machine. It declares no settings and states no interface. Its adapter contributes
to `flavors.(flavor).security.authorization` a realization of `machine_authority.act`, which names
the mechanism of the elevation and the group of each condition, as the adapter of an engine of
containers contributes the group of its endpoint. The authorization makes every account that has
the grant `machine_authority.act` a member of the group of its condition, so no list of
administrators exists beside the grants, and the authorization depends on no elevation.
