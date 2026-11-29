# Error

Every error of the module system is a value: an attribute set whose `variant` names its kind,
with the data of that kind, such as its `path` in the configuration. A check returns its errors
as a list and never throws. `description` turns an error into the text a person reads, through `descriptions`, the text of
every variant, which a domain extends with its own.
