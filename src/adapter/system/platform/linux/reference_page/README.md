# Reference page

Writes a record of the concept `reference` into `reference.html`, one static page without a server
and without the network. The page searches across every key, description and setting, lists the
keys of the tree on its left and shows the chosen node on its right: its description, the settings
of its port and its collection with their type and default, and every adapter with its settings,
its dependencies and the channels of its realizations. The record of a machine adds every instance with its values,
marks every value the configuration states, and offers a switch that lists only the nodes with such
a value.

The record replaces the text `@reference@` inside the element `script` of the page, with every `</`
written as `<\/`, so no text of a README ends that element. `foreign_code/reference.html` is the
page.
