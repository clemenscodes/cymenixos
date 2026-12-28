# lighting_core_lighting

The domain of the lighting, private to the family: only `lighting_application` names it. A `configuration` names its servers and every `device` by the
`controller_identity` of its controller, with its look of illumination, maybe its look of darkness,
and the sizes of its zones. A `look` is an effect, its colors, its speed, its brightness and its
direction. A `controller` is what a server reports: its name, its serial, its modes, its active
mode, its zones and the colors of its lights. From both, the configuration decides the
`controller_configuration` of every controller: the `action` values that resize its zones, update its mode
and its colors and pause between two of them, and the `check` its refreshed state passes once the
configuration took effect. A device named by its serial wins over one named by its name, and a controller
whose `mode_refresh` is a detour takes a new look only through another mode first.

The `lighting_state` is the `appearance` the devices show, illumination or darkness, and the
brightness, which a `brightness_adjustment` sets, such as `50`, or changes, such as `+25`.
