# Table

A table is an attribute set built from a list: `table` takes the name of an element, the value of
an element and the elements, and yields every value under its name, so a walk reads the result of
an element by its name instead of searching the list. Where two elements have the same name, the
first one stays.

The walks of the module system and of the domain share four helpers beside it: `identity`, the
function that yields its argument, `named_values`, the table of a list of names and a list of
values of the same positions, `path_item`, the item of a walk at a path, whose `key` is the path as
JSON, and `item_key`, the key of an item, by which a walk fills its table.
