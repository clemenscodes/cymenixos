# Printable value

Turns a value into one that JSON states without building anything: a derivation becomes its name,
a function the text `a function`, and a list or an attribute set the same with every element
turned. The reference of a machine passes through it, so `reference.json` names the package of a
setting and never evaluates one the machine does not use.
