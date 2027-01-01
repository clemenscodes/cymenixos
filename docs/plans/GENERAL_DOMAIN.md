# The general domain: plan for M2

> **For agentic workers:** REQUIRED SUB-SKILL: Use subagent-driven-development (recommended) or executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the general domain of `docs/ARCHITECTURE.md` on the module system of M1: the authority of a configuration and the markers of ports, the composition of `machine` and `environment` from packages of concepts, accounts, authentication policies, permissions with resources, conditions, grants and roles, and the assemblies of a machine and of an environment, so that alice cannot state a bootloader and a default text editor outside the text editors is refused.

**Architecture:** The module system gains markers of ports, specifications of structures and the membership, and still knows no machine. The general domain lives directly below `core`, one concept a directory, gathered by `core/default.nix` into the value `core`. `composition` builds the structures `machine` and `environment` from extensions and checks the markers of their locations. `machine_assembly` checks a whole machine with the environments it declares and assembles the machine and every environment apart, each under its own authority; `environment_assembly` assembles an environment its account owns.

**Tech Stack:** Nix 2.34 with `builtins` alone in `core` and `application`; the gates of M0.

## Global Constraints

- `CLAUDE.md`, `docs/STYLE.md` and `docs/GATES.md` bind every task. No step reads a file of Sous or assumes a path of it.
- Every identifier contains a noun and is written in snake case, none is shortened, none contains a word `docs/STYLE.md` refuses in names, and no name shadows another.
- No file of `core`, `application`, `docs` and `nix` contains a word of `nix/flake/checks/word/refused_forms.txt`, and no text contains an em dash.
- The code below `core` and `application` reaches `builtins` alone, and no function recurses.
- No Nix file contains a comment, and every directory with a `default.nix` has a `README.md` beside it.
- A flake sees tracked files alone: `git add` every new file before a gate runs.
- The gate is every check whose derivation the change alters, built side by side, and `evaluation`, as `docs/GATES.md` states, and only exit code 0 counts.
- A commit message has the form `type(scope): text` and names no assistant as its author or coauthor. A commit is signed; where gpg cannot sign, the work stops and the owner is told. Nothing is pushed.

---

### Task 1: Markers, specifications and memberships of the module system

**Files:**
- Create: `core/module_system/marker/{default.nix,README.md}`, `core/module_system/membership/{default.nix,README.md}`, `core/module_system/membership/tests/{default.nix,README.md}`
- Modify: `core/module_system/{default.nix,structure,port,error,type}`, `application/assembly`, `nix/flake/checks/default.nix` (replace each named file whole)

**Interfaces:**
- Consumes: the module system of M1.
- Produces:
  - `module_system.marker name`: `{ module_system_variant = "marker"; name; }`; a port states its markers in `markers`, `[]` by default.
  - `module_system.structure.specification structure specification`: the structure with the specification appended to `specifications`, `[]` for every new structure. A specification is `{ name; errors = { type, value, path }: [errors]; }`.
  - `module_system.type.specification_errors { type, value, path ? [] }`: the errors of every specification of every conforming structure the walk reaches.
  - `module_system.membership { name, member, collection }`: a specification whose errors contain a `membership_absence { path, collection_name }` where the field `member` states a value that is not among the values of the field `collection`, compared by their digest.
  - `module_system.error.descriptions`, the text of every variant, and `module_system.error.path_text`, the text of a path.
  - The use case `assembly` returns the errors of the specifications as a stage of their own, after the errors of the value and of the declarations.

- [ ] **Step 1: Write the cases first**

Create `core/module_system/membership/tests/README.md`:

```markdown
# The cases of the concept membership

Every case states a name, an outcome and its expectation, and the gate `evaluation` compares
them.
```

Create `core/module_system/membership/tests/default.nix`:

```nix
{module_system}: let
  inherit (module_system) adapter cost membership port structure type;
  editor_port = port {
    name = "environment.text_editor";
    adapter_cost = cost.activation;
  };
  zed = adapter {
    port = editor_port;
    name = "zed";
    implementation = _: {};
  };
  neovim = adapter {
    port = editor_port;
    name = "neovim";
    implementation = _: {};
  };
  environment =
    structure.specification (structure.closed "environment" {
      text_editors = structure.field (type.list (type.adapter editor_port)) {default = [];};
      default_text_editor = structure.field (type.option (type.adapter editor_port)) {default = null;};
    }) (membership {
      name = "default text editor";
      member = "default_text_editor";
      collection = "text_editors";
    });
  errors = value:
    type.specification_errors {
      type = environment;
      inherit value;
    };
in [
  {
    name = "a structure retains the specifications it receives";
    outcome = map (specification: specification.name) environment.specifications;
    expectation = ["default text editor"];
  }
  {
    name = "a default among the collection conforms to the membership";
    outcome = errors {
      text_editors = [(zed {}) (neovim {})];
      default_text_editor = neovim {};
    };
    expectation = [];
  }
  {
    name = "no default conforms to the membership";
    outcome = errors {text_editors = [(zed {})];};
    expectation = [];
  }
  {
    name = "a default outside the collection is a membership absence";
    outcome = errors {
      text_editors = [(zed {})];
      default_text_editor = neovim {};
    };
    expectation = [
      {
        variant = "membership_absence";
        path = ["default_text_editor"];
        collection_name = "text_editors";
      }
    ];
  }
  {
    name = "a port states its markers, and none by default";
    outcome = {
      bare =
        (port {
          name = "bare";
          adapter_cost = cost.activation;
        }).markers;
      marked =
        map (marker: marker.name)
        (port {
          name = "marked";
          adapter_cost = cost.activation;
          markers = [(module_system.marker "authority.machine")];
        }).markers;
    };
    expectation = {
      bare = [];
      marked = ["authority.machine"];
    };
  }
]
```

Replace the whole content of `nix/flake/checks/default.nix` with:

```nix
{
  callPackage,
  lib,
}: let
  source = lib.fileset.toSource {
    root = ../../..;
    fileset = lib.fileset.unions (map (name: lib.fileset.maybeMissing (../../.. + "/${name}")) ["application" "core" "docs" "nix"]);
  };
  module_system = import ../../../core/module_system;
  cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit module_system;}) [
    "core/module_system/error"
    "core/module_system/cost"
    "core/module_system/type"
    "core/module_system/structure"
    "core/module_system/record"
    "core/module_system/filling"
    "core/module_system/adapter"
    "core/module_system/membership"
    "application/assembly"
  ];
in {
  comment = callPackage ./comment {inherit source;};
  core = callPackage ./core {inherit source;};
  deadnix = callPackage ./deadnix {inherit source;};
  evaluation = callPackage ./evaluation {inherit cases;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}
```

- [ ] **Step 2: Run the gate and see it fail**

Run: `git add core application nix && nix flake check --print-build-logs`
Expected: exit code 1, with `error: attribute 'specification' missing`.

- [ ] **Step 3: Write the implementation**

Create `core/module_system/marker/README.md`:

```markdown
# Marker

A marker is a name a port states among its `markers`, as a trait of Carte names its supertraits.
The module system knows no marker of its own; a domain declares its markers, and its rules read
them from the ports of its locations.
```

Create `core/module_system/marker/default.nix`:

```nix
name: {
  module_system_variant = "marker";
  inherit name;
}
```

Create `core/module_system/membership/README.md`:

```markdown
# Membership

A membership is a specification of a structure: the value of its field `member`, where it states
one, is among the values of its field `collection`, compared by their digest. It is the location of
its own that names one of several adapters, such as the default text editor among the text
editors of an environment.
```

Create `core/module_system/membership/default.nix`:

```nix
{
  error,
  record,
}: {
  name,
  member,
  collection,
}: {
  inherit name;
  errors = {
    type,
    value,
    path,
  }: let
    member_type = type.fields.${member}.type;
    element_type =
      if member_type.variant == "option"
      then member_type.element
      else member_type;
    member_value = value.${member} or null;
    collection_values = value.${collection} or [];
    collection_digests = map (entry:
      record.digest {
        type = element_type;
        value = entry;
      })
    collection_values;
  in
    if
      member_value
      == null
      || builtins.elem (record.digest {
        type = element_type;
        value = member_value;
      })
      collection_digests
    then []
    else [
      (error.membership_absence {
        path = path ++ [member];
        collection_name = collection;
      })
    ];
}
```

Replace the whole content of `core/module_system/default.nix` with:

```nix
let
  error = import ./error;
  cost = import ./cost;
  type = import ./type {inherit error;};
  structure = import ./structure {inherit error cost;};
  record = import ./record {inherit type;};
  marker = import ./marker;
  membership = import ./membership {inherit error record;};
  port = import ./port {inherit structure;};
  adapter = import ./adapter {inherit error structure;};
  contribution = import ./contribution;
  filling = import ./filling {inherit type;};
in {
  inherit error cost type structure record marker membership filling port adapter contribution;
}
```

Replace the whole content of `core/module_system/structure/README.md` with:

```markdown
# Structure

A structure is a type with named fields. `closed` declares one that no extension changes, `open`
one that an `extension` adds fields to, and every field an extension adds has a default. A
`field` has its type, its cost and maybe its default. A value never contains a field its
structure lacks, whether the structure is open or closed. An extension that breaks a rule
records its errors in `declaration_errors`. `specification` adds a specification to a structure,
a rule over a whole value of it, such as a membership.
```

Replace the whole content of `core/module_system/structure/default.nix` with:

```nix
{
  error,
  cost,
}: let
  structure_value = openness: name: fields: {
    variant = "structure";
    inherit name openness fields;
    declaration_errors = [];
    specifications = [];
  };
  extension = structure: fields: let
    names = builtins.attrNames fields;
    closure_errors =
      if structure.openness == "open"
      then []
      else
        map (field_name:
          error.structure_closure {
            structure_name = structure.name;
            inherit field_name;
          })
        names;
    collision_errors = map (field_name:
      error.field_collision {
        structure_name = structure.name;
        inherit field_name;
      })
    (builtins.filter (name: builtins.hasAttr name structure.fields) names);
    absence_errors = map (field_name:
      error.default_absence {
        structure_name = structure.name;
        inherit field_name;
      })
    (builtins.filter (name: !(builtins.hasAttr "default" fields.${name})) names);
  in
    structure
    // {
      fields = structure.fields // fields;
      declaration_errors = structure.declaration_errors ++ closure_errors ++ collision_errors ++ absence_errors;
    };
in {
  closed = structure_value "closed";
  open = structure_value "open";
  field = type: declaration:
    {
      inherit type;
      cost = declaration.cost or cost.activation;
    }
    // (
      if builtins.hasAttr "default" declaration
      then {inherit (declaration) default;}
      else {}
    );
  specification = structure: specification: structure // {specifications = structure.specifications ++ [specification];};
  inherit extension;
}
```

Replace the whole content of `core/module_system/port/README.md` with:

```markdown
# Port

A port is the record of a concept: its `name`, the cost of replacing its adapter, its settings,
its interface, its dependencies, the structure of the contributions it receives, and its markers. A
port names no tool.
```

Replace the whole content of `core/module_system/port/default.nix` with:

```nix
{structure}: declaration: {
  module_system_variant = "port";
  inherit (declaration) name adapter_cost;
  settings = declaration.settings or (structure.closed "${declaration.name} settings" {});
  interface = declaration.interface or (structure.closed "${declaration.name} interface" {});
  dependencies = declaration.dependencies or {};
  reception = declaration.reception or null;
  markers = declaration.markers or [];
}
```

Replace the whole content of `core/module_system/error/README.md` with:

```markdown
# Error

Every error of the module system is a value: an attribute set whose `variant` names its kind,
with the data of that kind, such as its `path` in the configuration. A check returns its errors
as a list and never throws. `description` turns an error into the text a person reads, through `descriptions`, the text of
every variant, which a domain extends with its own.
```

Replace the whole content of `core/module_system/error/default.nix` with:

```nix
let
  path_text = path:
    if path == []
    then "the configuration"
    else
      builtins.foldl' (
        text: element:
          if builtins.isInt element
          then "${text}[${toString element}]"
          else if text == ""
          then element
          else "${text}.${element}"
      ) ""
      path;
  descriptions = {
    type_mismatch = error: "${path_text error.path}: expected ${error.expectation}, found ${error.finding}";
    unknown_field = error: "${path_text error.path}: the structure ${error.structure_name} has no such field";
    missing_field = error: "${path_text error.path}: the field is missing, and the structure ${error.structure_name} states no default for it";
    field_collision = error: "the structure ${error.structure_name} receives the field ${error.field_name} twice";
    structure_closure = error: "the structure ${error.structure_name} is closed, so no extension adds the field ${error.field_name}";
    default_absence = error: "the extension of the structure ${error.structure_name} adds the field ${error.field_name} without a default";
    port_mismatch = error: "${path_text error.path}: expected an adapter of the port ${error.expectation}, found an adapter of the port ${error.finding}";
    dependency_shape = error: "the dependency ${error.dependency_name} of the adapter ${error.adapter_name} of the port ${error.port_name} is no location of adapters";
    dependency_absence = error: "${path_text error.path}: the dependency ${error.dependency_name} needs an adapter of the port ${error.port_name}, and the configuration selects none";
    dependency_excess = error: "${path_text error.path}: the dependency ${error.dependency_name} takes no more than a single adapter of the port ${error.port_name}, and the configuration selects ${toString error.count}";
    receiver_absence = error: "${path_text error.path}: the adapter contributes to the port ${error.port_name}, which is not among its receivers";
    reception_absence = error: "${path_text error.path}: the port ${error.port_name} receives no contributions";
    cycle = error: "the adapters at ${builtins.concatStringsSep " -> " (map path_text error.paths)} depend on each other in a cycle";
    membership_absence = error: "${path_text error.path}: the value is not among the values of ${error.collection_name}";
  };
in {
  type_mismatch = {
    path,
    expectation,
    finding,
  }: {
    variant = "type_mismatch";
    inherit path expectation finding;
  };
  unknown_field = {
    path,
    structure_name,
  }: {
    variant = "unknown_field";
    inherit path structure_name;
  };
  missing_field = {
    path,
    structure_name,
  }: {
    variant = "missing_field";
    inherit path structure_name;
  };
  field_collision = {
    structure_name,
    field_name,
  }: {
    variant = "field_collision";
    inherit structure_name field_name;
  };
  structure_closure = {
    structure_name,
    field_name,
  }: {
    variant = "structure_closure";
    inherit structure_name field_name;
  };
  default_absence = {
    structure_name,
    field_name,
  }: {
    variant = "default_absence";
    inherit structure_name field_name;
  };
  port_mismatch = {
    path,
    expectation,
    finding,
  }: {
    variant = "port_mismatch";
    inherit path expectation finding;
  };
  dependency_shape = {
    port_name,
    adapter_name,
    dependency_name,
  }: {
    variant = "dependency_shape";
    inherit port_name adapter_name dependency_name;
  };
  dependency_absence = {
    path,
    dependency_name,
    port_name,
  }: {
    variant = "dependency_absence";
    inherit path dependency_name port_name;
  };
  dependency_excess = {
    path,
    dependency_name,
    port_name,
    count,
  }: {
    variant = "dependency_excess";
    inherit path dependency_name port_name count;
  };
  receiver_absence = {
    path,
    port_name,
  }: {
    variant = "receiver_absence";
    inherit path port_name;
  };
  reception_absence = {
    path,
    port_name,
  }: {
    variant = "reception_absence";
    inherit path port_name;
  };
  cycle = {paths}: {
    variant = "cycle";
    inherit paths;
  };
  membership_absence = {
    path,
    collection_name,
  }: {
    variant = "membership_absence";
    inherit path collection_name;
  };
  inherit descriptions path_text;
  description = error: descriptions.${error.variant} error;
}
```

Replace the whole content of `core/module_system/type/README.md` with:

```markdown
# Type

The types of values and locations: `text`, `integer`, `boolean`, `derivation`, `list`, `map`,
`option`, `enumeration`, a structure from `structure`, and `adapter`, the location of exactly one
adapter of a port. `errors` checks a value against a type and returns every error with its path.
`items` and `children` walk a value along its type with `builtins.genericClosure`, so no function
recurses; the record and the filling compose their results from the same walk through `composition`.
`specification_errors` runs every specification of every structure the walk reaches.
```

Replace the whole content of `core/module_system/type/default.nix` with:

```nix
{error}: let
  derivation_presence = value: builtins.isAttrs value && (value.type or null) == "derivation";
  selection_presence = value: builtins.isAttrs value && (value.module_system_variant or null) == "selection";
  adapter_presence = value: builtins.isAttrs value && (value.module_system_variant or null) == "adapter";
  attribute_set_presence = value: builtins.isAttrs value && !(derivation_presence value) && !(selection_presence value) && !(adapter_presence value);
  finding = value:
    if builtins.isString value
    then "a text"
    else if builtins.isInt value
    then "an integer"
    else if builtins.isBool value
    then "a boolean"
    else if builtins.isFloat value
    then "a floating point number"
    else if builtins.isPath value
    then "a path"
    else if builtins.isList value
    then "a list"
    else if builtins.isFunction value
    then "a function"
    else if value == null
    then "nothing"
    else if derivation_presence value
    then "a derivation"
    else if selection_presence value
    then "an adapter of the port ${value.adapter.port.name}"
    else if adapter_presence value
    then "the adapter ${value.name} without its settings"
    else "an attribute set";
  expectations = {
    text = _: "a text";
    integer = _: "an integer";
    boolean = _: "a boolean";
    derivation = _: "a derivation";
    list = _: "a list";
    map = _: "a map";
    option = type: "nothing or ${expectation type.element}";
    enumeration = type: "a text among ${builtins.concatStringsSep ", " type.names}";
    structure = type: "a structure ${type.name}";
    adapter = type: "an adapter of the port ${type.port.name}";
  };
  expectation = type: expectations.${type.variant} type;
  conformities = {
    text = _: builtins.isString;
    integer = _: builtins.isInt;
    boolean = _: builtins.isBool;
    derivation = _: derivation_presence;
    list = _: builtins.isList;
    map = _: attribute_set_presence;
    option = _: _: true;
    enumeration = type: value: builtins.isString value && builtins.elem value type.names;
    structure = _: attribute_set_presence;
    adapter = _: selection_presence;
  };
  conformity = subject: conformities.${subject.type.variant} subject.type subject.value;
  item = {
    path,
    depth,
    type,
    value,
  }: {
    key = builtins.toJSON {inherit path depth;};
    inherit path depth type value;
  };
  field_items = parent:
    map (name:
      item {
        path = parent.path ++ [name];
        depth = parent.depth + 1;
        type = parent.type.fields.${name}.type;
        value = parent.value.${name};
      })
    (builtins.filter (name: builtins.hasAttr name parent.type.fields) (builtins.attrNames parent.value));
  child_listings = {
    text = _: [];
    integer = _: [];
    boolean = _: [];
    derivation = _: [];
    enumeration = _: [];
    list = parent:
      builtins.genList (index:
        item {
          path = parent.path ++ [index];
          depth = parent.depth + 1;
          type = parent.type.element;
          value = builtins.elemAt parent.value index;
        })
      (builtins.length parent.value);
    map = parent:
      map (name:
        item {
          path = parent.path ++ [name];
          depth = parent.depth + 1;
          type = parent.type.element;
          value = parent.value.${name};
        })
      (builtins.attrNames parent.value);
    option = parent:
      if parent.value == null
      then []
      else [
        (item {
          inherit (parent) path;
          depth = parent.depth + 1;
          type = parent.type.element;
          inherit (parent) value;
        })
      ];
    structure = field_items;
    adapter = parent: [
      (item {
        inherit (parent) path;
        depth = parent.depth + 1;
        type = parent.value.adapter.settings;
        value = parent.value.settings;
      })
    ];
  };
  children = parent:
    if conformity parent && !(port_difference parent)
    then child_listings.${parent.type.variant} parent
    else [];
  port_difference = parent: parent.type.variant == "adapter" && parent.value.adapter.port.name != parent.type.port.name;
  structure_errors = parent:
    map (name:
      error.unknown_field {
        path = parent.path ++ [name];
        structure_name = parent.type.name;
      })
    (builtins.filter (name: !(builtins.hasAttr name parent.type.fields)) (builtins.attrNames parent.value))
    ++ map (name:
      error.missing_field {
        path = parent.path ++ [name];
        structure_name = parent.type.name;
      })
    (builtins.filter (name: !(builtins.hasAttr name parent.value) && !(builtins.hasAttr "default" parent.type.fields.${name})) (builtins.attrNames parent.type.fields));
  item_errors = parent:
    if !(conformity parent)
    then [
      (error.type_mismatch {
        inherit (parent) path;
        expectation = expectation parent.type;
        finding = finding parent.value;
      })
    ]
    else if port_difference parent
    then [
      (error.port_mismatch {
        inherit (parent) path;
        expectation = parent.type.port.name;
        finding = parent.value.adapter.port.name;
      })
    ]
    else if parent.type.variant == "structure"
    then structure_errors parent
    else [];
  items = {
    type,
    value,
    path ? [],
  }:
    builtins.genericClosure {
      startSet = [
        (item {
          inherit path type value;
          depth = 0;
        })
      ];
      operator = children;
    };
  composition = compositions: arguments: let
    walked_items = items arguments;
    table = builtins.listToAttrs (map (walked_item: {
        name = walked_item.key;
        value = compositions.${walked_item.type.variant} walked_item (map (child: table.${child.key}) (children walked_item));
      })
      walked_items);
  in
    table.${(builtins.head walked_items).key};
in {
  text = {variant = "text";};
  integer = {variant = "integer";};
  boolean = {variant = "boolean";};
  derivation = {variant = "derivation";};
  list = element: {
    variant = "list";
    inherit element;
  };
  map = element: {
    variant = "map";
    inherit element;
  };
  option = element: {
    variant = "option";
    inherit element;
  };
  enumeration = names: {
    variant = "enumeration";
    inherit names;
  };
  adapter = port: {
    variant = "adapter";
    inherit port;
  };
  inherit items children composition expectation finding selection_presence;
  errors = arguments: builtins.concatMap item_errors (items arguments);
  specification_errors = arguments:
    builtins.concatMap (subject:
      builtins.concatMap (specification:
        specification.errors {
          inherit (subject) type value path;
        })
      subject.type.specifications)
    (builtins.filter (subject: subject.type.variant == "structure" && conformity subject) (items arguments));
}
```

Replace the whole content of `application/assembly/README.md` with:

```markdown
# Assembly

The use case `assembly` checks a configuration against its structure and its specifications, gathers its selections into
nodes by their digest, resolves the dependencies of every node, refuses a cycle, runs every
implementation with its filled settings, the interfaces of its dependencies and the
contributions it receives, checks every contribution and interface, and yields the interfaces,
the contributions and the manifest. It returns its errors in stages, so an error never hides
behind a consequence of an earlier one.
```

Replace the whole content of `application/assembly/default.nix` with:

```nix
{module_system}: {
  structure,
  configuration,
}: let
  inherit (module_system) error filling record type;
  value_errors = type.errors {
    type = structure;
    value = configuration;
  };
  selection_entries =
    map (item: {
      name = record.digest {inherit (item) type value;};
      value = item;
    })
    (builtins.filter (item: item.type.variant == "adapter" && type.selection_presence item.value && item.value.adapter.port.name == item.type.port.name) (type.items {
      type = structure;
      value = configuration;
    }));
  first_selections = builtins.listToAttrs selection_entries;
  grouped_selections = builtins.groupBy (entry: entry.name) selection_entries;
  nodes =
    builtins.mapAttrs (digest: item: {
      inherit digest;
      inherit (item) path;
      paths = map (entry: entry.value.path) grouped_selections.${digest};
      inherit (item.value) adapter;
      settings = filling {
        type = item.value.adapter.settings;
        value = item.value.settings;
      };
    })
    first_selections;
  node_list = builtins.attrValues nodes;
  adapters = builtins.listToAttrs (map (node: {
      name = "${node.adapter.port.name}/${node.adapter.name}";
      value = node.adapter;
    })
    node_list);
  declaration_errors = structure.declaration_errors ++ builtins.concatMap (adapter: adapter.declaration_errors) (builtins.attrValues adapters);
  port_nodes = builtins.groupBy (node: node.adapter.port.name) node_list;
  dependency_port_name = dependency_type:
    if dependency_type.variant == "adapter"
    then dependency_type.port.name
    else dependency_type.element.port.name;
  resolutions = builtins.mapAttrs (_: node:
    builtins.mapAttrs (dependency_name: dependency_type: let
      port_name = dependency_port_name dependency_type;
      candidates = port_nodes.${port_name} or [];
      count = builtins.length candidates;
    in {
      inherit candidates;
      errors =
        if dependency_type.variant == "adapter" && count == 0
        then [
          (error.dependency_absence {
            inherit (node) path;
            inherit dependency_name port_name;
          })
        ]
        else if dependency_type.variant != "list" && count > 1
        then [
          (error.dependency_excess {
            inherit (node) path;
            inherit dependency_name port_name count;
          })
        ]
        else [];
    })
    node.adapter.dependencies)
  nodes;
  dependency_errors = builtins.concatMap (node_resolutions: builtins.concatMap (resolution: resolution.errors) (builtins.attrValues node_resolutions)) (builtins.attrValues resolutions);
  receptions = builtins.groupBy (reception: reception.port_name) (builtins.concatMap (node:
    map (receiver: {
      port_name = receiver.name;
      contributor = node.digest;
    })
    node.adapter.receivers)
  node_list);
  predecessors = builtins.mapAttrs (digest: node:
    builtins.concatMap (resolution: map (candidate: candidate.digest) resolution.candidates) (builtins.attrValues resolutions.${digest})
    ++ map (reception: reception.contributor) (receptions.${node.adapter.port.name} or []))
  nodes;
  removal_states = builtins.genericClosure {
    startSet = [
      {
        key = 0;
        remaining = builtins.mapAttrs (_: _: true) nodes;
      }
    ];
    operator = state: let
      free_digests = builtins.filter (digest: !(builtins.any (predecessor: builtins.hasAttr predecessor state.remaining) predecessors.${digest})) (builtins.attrNames state.remaining);
    in
      if free_digests == []
      then []
      else [
        {
          key = state.key + 1;
          remaining = builtins.removeAttrs state.remaining free_digests;
        }
      ];
  };
  cyclic_remainder = (builtins.elemAt removal_states (builtins.length removal_states - 1)).remaining;
  cyclic_predecessor = digest: builtins.head (builtins.filter (predecessor: builtins.hasAttr predecessor cyclic_remainder) predecessors.${digest});
  cycle_walk = builtins.genericClosure {
    startSet = [{key = builtins.head (builtins.attrNames cyclic_remainder);}];
    operator = step: [{key = cyclic_predecessor step.key;}];
  };
  walk_digests = map (step: step.key) cycle_walk;
  cycle_entry = cyclic_predecessor (builtins.elemAt walk_digests (builtins.length walk_digests - 1));
  cycle_start = builtins.head (builtins.filter (index: builtins.elemAt walk_digests index == cycle_entry) (builtins.genList (index: index) (builtins.length walk_digests)));
  cycle_length = builtins.length walk_digests - cycle_start;
  cycle_digests = builtins.genList (index: builtins.elemAt walk_digests (cycle_start + cycle_length - 1 - index)) cycle_length;
  cycle_errors =
    if cyclic_remainder == {}
    then []
    else [(error.cycle {paths = map (digest: nodes.${digest}.path) cycle_digests;})];
  results =
    builtins.mapAttrs (digest: node: let
      outcome = node.adapter.implementation {
        inherit (node) settings;
        dependencies = builtins.mapAttrs (dependency_name: dependency_type: let
          interfaces = map (candidate: results.${candidate.digest}.interface) resolutions.${digest}.${dependency_name}.candidates;
        in
          if dependency_type.variant == "list"
          then interfaces
          else if interfaces == []
          then null
          else builtins.head interfaces)
        node.adapter.dependencies;
        contributions = map (contribution: contribution.value) (builtins.filter (contribution: contribution.receiver.name == node.adapter.port.name) (builtins.concatMap (reception: results.${reception.contributor}.contributions) (receptions.${node.adapter.port.name} or [])));
      };
    in {
      interface = outcome.interface or {};
      contributions = outcome.contributions or [];
    })
    nodes;
  contribution_errors = builtins.concatMap (node:
    builtins.concatLists (builtins.genList (index: let
      contribution = builtins.elemAt results.${node.digest}.contributions index;
      path = node.path ++ ["contributions" index];
    in
      if !(builtins.any (receiver: receiver.name == contribution.receiver.name) node.adapter.receivers)
      then [
        (error.receiver_absence {
          inherit path;
          port_name = contribution.receiver.name;
        })
      ]
      else if contribution.receiver.reception == null
      then [
        (error.reception_absence {
          inherit path;
          port_name = contribution.receiver.name;
        })
      ]
      else
        type.errors {
          type = contribution.receiver.reception;
          inherit (contribution) value;
          inherit path;
        }) (builtins.length results.${node.digest}.contributions)))
  node_list;
  interface_errors = builtins.concatMap (node:
    type.errors {
      type = node.adapter.port.interface;
      value = results.${node.digest}.interface;
      path = node.path ++ ["interface"];
    })
  node_list;
  manifest = map (node: {
    inherit (node) digest paths;
    port_name = node.adapter.port.name;
    adapter_name = node.adapter.name;
    adapter_cost = node.adapter.port.adapter_cost.name;
    setting_costs = builtins.mapAttrs (_: field: field.cost.name) node.adapter.settings.fields;
  }) (builtins.sort (left: right: builtins.toJSON left.path < builtins.toJSON right.path) node_list);
  early_errors = value_errors ++ declaration_errors;
  specification_errors = type.specification_errors {
    type = structure;
    value = configuration;
  };
  graph_errors = dependency_errors ++ cycle_errors;
in
  if early_errors != []
  then {errors = early_errors;}
  else if specification_errors != []
  then {errors = specification_errors;}
  else if graph_errors != []
  then {errors = graph_errors;}
  else if contribution_errors != []
  then {errors = contribution_errors;}
  else if interface_errors != []
  then {errors = interface_errors;}
  else {
    errors = [];
    interfaces = builtins.mapAttrs (_: result: result.interface) results;
    contributions = builtins.mapAttrs (_: result: map (contribution: contribution.value) result.contributions) results;
    inherit manifest;
  }
```

- [ ] **Step 4: Format, stage and run the gate**

Run: `alejandra --quiet core application nix && alejandra --check core application nix`
Expected: `Congratulations! Your code complies with the Alejandra style.` A first pass may leave a file that the check still refuses; then run `alejandra --quiet` once more.

Run: `git add core application nix && nix flake check --print-build-logs`
Expected: exit code 0, and `evaluation> [EVALUATION] 50 cases agree with their expectation.`; where the line is missing because the gate was built before, `nix log .#checks.x86_64-linux.evaluation` shows it.

- [ ] **Step 5: Commit**

```bash
git add core application nix
git commit --message "feat(module_system): markers of ports, specifications of structures and memberships"
```

### Task 2: Authority, errors, authentication, permissions and accounts of the general domain

**Files:**
- Create: `core/{default.nix,README.md}`, and `default.nix` and `README.md` below `core/authority`, `core/error`, `core/authentication`, `core/permission`, `core/account`
- Create: `tests/{default.nix,README.md}` below `core/authority`, `core/authentication`, `core/permission`
- Modify: `nix/flake/checks/default.nix` (replace it whole)

**Interfaces:**
- Consumes: the module system with its markers.
- Produces:
  - `core`, the value of `core/default.nix`, with `module_system`, `authority`, `error`, `authentication`, `permission` and `account`. The gate `evaluation` runs the cases of `core_cases` with `{core}` and those of `module_system_cases` with `{module_system}`.
  - `authority`: `machine_marker`, `account_marker`, `machine` and `account <name>`.
  - `error`: the errors `authority_mismatch`, `authority_absence`, `action_absence`, `acknowledgement_absence`, `ownership_mismatch`, `description` over every variant of the module system and of the domain, and `prefixed_error prefix error`, the error with the prefix in front of its `path` and of every path of its `paths`.
  - `authentication`: `factor_port`, the port `authentication.factor` of the machine; `policy`, the recursive structure of a policy; and `factor`, `conjunction`, `disjunction`, `threshold`.
  - `permission`: the structures `resource_kind_structure`, `owner_structure`, `resource_structure`, `condition_structure`, `grant_structure`, `role_structure`, `account_authorization_structure`, `authorization_structure`; the constructors `resource_kind`, `resource`, `machine_owner`, `account_owner`, `condition.{presence,origin_seat,origin_network,authentication,conjunction,disjunction,negation}`, `grant resource actions declaration`, `role name grants`, `acknowledgement.machine_authority`; `errors { authorization, path ? [], account_name ? null }` and `effective_grants { authorization, account_name }`.
  - `account environment`: the structure of an account, whose `environment` is an option of that environment.

- [ ] **Step 1: Write the cases first**

Create `core/authority/tests/README.md`:

```markdown
# The cases of the concept authority

Every case states a name, an outcome and its expectation, and the gate `evaluation` compares
them.
```

Create `core/authority/tests/default.nix`:

```nix
{core}: let
  inherit (core) authority;
in [
  {
    name = "the markers of the machine and of an account differ";
    outcome = [authority.machine_marker.name authority.account_marker.name];
    expectation = ["authority.machine" "authority.account"];
  }
  {
    name = "the authority of an account names its account";
    outcome = authority.account "alice";
    expectation = {
      variant = "authority";
      name = "account";
      account_name = "alice";
    };
  }
]
```

Create `core/authentication/tests/README.md`:

```markdown
# The cases of the concept authentication

Every case states a name, an outcome and its expectation, and the gate `evaluation` compares
them.
```

Create `core/authentication/tests/default.nix`:

```nix
{core}: let
  inherit (core) authentication;
  inherit (core.module_system) adapter type;
  passphrase = adapter {
    port = authentication.factor_port;
    name = "passphrase";
    implementation = _: {};
  };
  fido2 = adapter {
    port = authentication.factor_port;
    name = "fido2";
    implementation = _: {};
  };
  policy = authentication.conjunction [
    (authentication.factor (passphrase {}))
    (authentication.threshold 1 [(authentication.factor (fido2 {}))])
  ];
in [
  {
    name = "a conjunction of a factor and a threshold conforms to the policy";
    outcome = type.errors {
      type = authentication.policy;
      value = policy;
    };
    expectation = [];
  }
  {
    name = "a factor belongs to the machine";
    outcome = map (marker: marker.name) authentication.factor_port.markers;
    expectation = ["authority.machine"];
  }
  {
    name = "a policy refuses a variant it does not know";
    outcome = map (entry: entry.variant) (type.errors {
      type = authentication.policy;
      value = {variant = "majority";};
    });
    expectation = ["type_mismatch"];
  }
]
```

Create `core/permission/tests/README.md`:

```markdown
# The cases of the concept permission

Every case states a name, an outcome and its expectation, and the gate `evaluation` compares
them.
```

Create `core/permission/tests/default.nix`:

```nix
{core}: let
  inherit (core) permission;
  audio = permission.resource {
    name = "audio";
    kind = permission.resource_kind {
      name = "audio";
      actions = ["use"];
    };
  };
  desktop = permission.role "desktop" [(permission.grant audio ["use"] {condition = permission.condition.presence;})];
  authorization = {
    accounts.alice = {
      roles = [desktop];
      grants = [(permission.grant audio ["record"] {})];
    };
  };
in [
  {
    name = "an action the resource kind lacks is an action absence";
    outcome = permission.errors {inherit authorization;};
    expectation = [
      {
        variant = "action_absence";
        path = ["accounts" "alice" "grants" 0 "actions" 0];
        kind_name = "audio";
        action_name = "record";
      }
    ];
  }
  {
    name = "the effective grants of an account name the role of every grant";
    outcome = permission.effective_grants {
      inherit authorization;
      account_name = "alice";
    };
    expectation = [
      {
        resource_name = "audio";
        actions = ["record"];
        role_name = null;
      }
      {
        resource_name = "audio";
        actions = ["use"];
        role_name = "desktop";
      }
    ];
  }
  {
    name = "a negation is a condition of a single condition";
    outcome = permission.condition.negation permission.condition.origin_network;
    expectation = {
      variant = "negation";
      conditions = [{variant = "origin_network";}];
    };
  }
]
```

Replace the whole content of `nix/flake/checks/default.nix` with:

```nix
{
  callPackage,
  lib,
}: let
  source = lib.fileset.toSource {
    root = ../../..;
    fileset = lib.fileset.unions (map (name: lib.fileset.maybeMissing (../../.. + "/${name}")) ["application" "core" "docs" "nix"]);
  };
  core = import ../../../core;
  inherit (core) module_system;
  module_system_cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit module_system;}) [
    "core/module_system/error"
    "core/module_system/cost"
    "core/module_system/type"
    "core/module_system/structure"
    "core/module_system/record"
    "core/module_system/filling"
    "core/module_system/adapter"
    "core/module_system/membership"
    "application/assembly"
  ];
  core_cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit core;}) [
    "core/authority"
    "core/authentication"
    "core/permission"
  ];
in {
  comment = callPackage ./comment {inherit source;};
  core = callPackage ./core {inherit source;};
  deadnix = callPackage ./deadnix {inherit source;};
  evaluation = callPackage ./evaluation {cases = module_system_cases ++ core_cases;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}
```

- [ ] **Step 2: Run the gate and see it fail**

Run: `git add core nix && nix flake check --print-build-logs`
Expected: exit code 1, with `error: Path 'core/default.nix' does not exist in Git repository "...".`.

- [ ] **Step 3: Write the implementation**

Create `core/README.md`:

```markdown
# Core

The domain. `module_system` knows no machine; beside it, the general domain applies to every
machine: `authority`, `error`, `authentication`, `permission` and `account`. `default.nix` gathers
them into the value `core`. The code below `core` reaches `builtins` alone.
```

Create `core/default.nix`:

```nix
let
  module_system = import ./module_system;
  authority = import ./authority {inherit module_system;};
  error = import ./error {inherit module_system;};
  authentication = import ./authentication {inherit module_system authority;};
  permission = import ./permission {inherit module_system authentication error;};
  account = import ./account {inherit module_system;};
in {
  inherit module_system authority error authentication permission account;
}
```

Create `core/authority/README.md`:

```markdown
# Authority

Who decides a configuration: the operator of the machine, `machine`, or an account, `account
<name>`. A port states which of the two its locations belong to through a marker, `machine_marker`
or `account_marker`. How a platform realizes the authority of the machine, such as root on Linux,
is knowledge of its adapters.
```

Create `core/authority/default.nix`:

```nix
{module_system}: {
  machine_marker = module_system.marker "authority.machine";
  account_marker = module_system.marker "authority.account";
  machine = {
    variant = "authority";
    name = "machine";
  };
  account = account_name: {
    variant = "authority";
    name = "account";
    inherit account_name;
  };
}
```

Create `core/error/README.md`:

```markdown
# Error

The errors of the general domain, each a value whose `variant` names its kind, beside those of
the module system. `description` turns an error of either into the text a person reads, and
`prefixed_error` moves an error into a location of a larger configuration, such as the environment
of an account inside the configuration of its machine.
```

Create `core/error/default.nix`:

```nix
{module_system}: let
  inherit (module_system.error) path_text;
  owner_text = owner:
    if owner.variant == "machine"
    then "the machine"
    else "the account ${owner.account_name}";
  descriptions = {
    authority_mismatch = error: "the structure ${error.structure_name} receives the field ${error.field_name}, whose port ${error.port_name} belongs to ${error.finding} and not to ${error.expectation}";
    authority_absence = error: "the structure ${error.structure_name} receives the field ${error.field_name}, whose port ${error.port_name} names no authority";
    action_absence = error: "${path_text error.path}: the resource kind ${error.kind_name} has no action ${error.action_name}";
    acknowledgement_absence = error: "${path_text error.path}: the action ${error.action_name} of the resource kind ${error.kind_name} equals the authority of the machine, and the grant states no acknowledgement of it";
    ownership_mismatch = error: "${path_text error.path}: the resource ${error.resource_name} belongs to ${owner_text error.owner}, so the account ${error.account_name} grants nothing of it";
  };
  all_descriptions = module_system.error.descriptions // descriptions;
in {
  authority_mismatch = {
    structure_name,
    field_name,
    port_name,
    expectation,
    finding,
  }: {
    variant = "authority_mismatch";
    inherit structure_name field_name port_name expectation finding;
  };
  authority_absence = {
    structure_name,
    field_name,
    port_name,
  }: {
    variant = "authority_absence";
    inherit structure_name field_name port_name;
  };
  action_absence = {
    path,
    kind_name,
    action_name,
  }: {
    variant = "action_absence";
    inherit path kind_name action_name;
  };
  acknowledgement_absence = {
    path,
    kind_name,
    action_name,
  }: {
    variant = "acknowledgement_absence";
    inherit path kind_name action_name;
  };
  ownership_mismatch = {
    path,
    resource_name,
    owner,
    account_name,
  }: {
    variant = "ownership_mismatch";
    inherit path resource_name owner account_name;
  };
  descriptions = all_descriptions;
  description = error: all_descriptions.${error.variant} error;
  prefixed_error = prefix: error:
    error
    // (
      if builtins.hasAttr "path" error
      then {path = prefix ++ error.path;}
      else {}
    )
    // (
      if builtins.hasAttr "paths" error
      then {paths = map (path: prefix ++ path) error.paths;}
      else {}
    );
}
```

Create `core/authentication/README.md`:

```markdown
# Authentication

A policy of factors: a single `factor`, the `conjunction` of policies, their `disjunction`, or the
`threshold` of a count of them. A factor is an adapter of the port `authentication.factor`, such
as a passphrase or a key of FIDO2, and belongs to the machine. The same policy confirms a grant
and unlocks a volume.
```

Create `core/authentication/default.nix`:

```nix
{
  module_system,
  authority,
}: let
  inherit (module_system) cost port structure type;
  factor_port = port {
    name = "authentication.factor";
    adapter_cost = cost.activation;
    markers = [authority.machine_marker];
  };
  policy = structure.closed "authentication policy" {
    variant = structure.field (type.enumeration ["factor" "conjunction" "disjunction" "threshold"]) {};
    factor = structure.field (type.option (type.adapter factor_port)) {default = null;};
    policies = structure.field (type.list policy) {default = [];};
    count = structure.field type.integer {default = 0;};
  };
in {
  inherit factor_port policy;
  factor = selection: {
    variant = "factor";
    factor = selection;
  };
  conjunction = policies: {
    variant = "conjunction";
    inherit policies;
  };
  disjunction = policies: {
    variant = "disjunction";
    inherit policies;
  };
  threshold = count: policies: {
    variant = "threshold";
    inherit count policies;
  };
}
```

Create `core/permission/README.md`:

```markdown
# Permission

What a principal may do while the machine runs. A `resource` has its `resource_kind`, whose
actions are a closed set and whose escalations equal the authority of the machine, and its
`owner`, the machine or an account. A `grant` gives a resource and some of its actions under a
`condition`; an escalation needs its `acknowledgement`. A `role` is a named bundle of grants, and
an `authorization` gives every account its roles and its own grants.

`errors` refuses an action the kind lacks, an escalation without acknowledgement, and, in the
authorization of an account, a grant of a resource that account does not own. `effective_grants`
lists what an account may do and through which role.
```

Create `core/permission/default.nix`:

```nix
{
  module_system,
  authentication,
  error,
}: let
  inherit (module_system) structure type;
  machine_owner = {variant = "machine";};
  resource_kind_structure = structure.closed "resource kind" {
    name = structure.field type.text {};
    actions = structure.field (type.list type.text) {};
    escalations = structure.field (type.list type.text) {default = [];};
  };
  owner_structure = structure.closed "owner" {
    variant = structure.field (type.enumeration ["machine" "account"]) {};
    account_name = structure.field (type.option type.text) {default = null;};
  };
  resource_structure = structure.closed "resource" {
    name = structure.field type.text {};
    kind = structure.field resource_kind_structure {};
    owner = structure.field owner_structure {default = machine_owner;};
  };
  condition_structure = structure.closed "condition" {
    variant = structure.field (type.enumeration ["presence" "origin_seat" "origin_network" "authentication" "conjunction" "disjunction" "negation"]) {};
    conditions = structure.field (type.list condition_structure) {default = [];};
    policy = structure.field (type.option authentication.policy) {default = null;};
  };
  grant_structure = structure.closed "grant" {
    resource = structure.field resource_structure {};
    actions = structure.field (type.list type.text) {};
    condition = structure.field (type.option condition_structure) {default = null;};
    acknowledgement = structure.field (type.option (type.enumeration ["machine_authority"])) {default = null;};
  };
  role_structure = structure.closed "role" {
    name = structure.field type.text {};
    grants = structure.field (type.list grant_structure) {default = [];};
  };
  account_authorization_structure = structure.closed "account authorization" {
    roles = structure.field (type.list role_structure) {default = [];};
    grants = structure.field (type.list grant_structure) {default = [];};
  };
  authorization_structure = structure.closed "authorization" {
    accounts = structure.field (type.map account_authorization_structure) {default = {};};
  };
  indexed_entries = entries:
    builtins.genList (index: {
      inherit index;
      entry = builtins.elemAt entries index;
    }) (builtins.length entries);
  located_grants = authorization_value:
    builtins.concatMap (account_name: let
      account_value = authorization_value.accounts.${account_name};
      account_path = ["accounts" account_name];
    in
      map (publication: {
        inherit account_name;
        role_name = null;
        grant = publication.entry;
        path = account_path ++ ["grants" publication.index];
      }) (indexed_entries (account_value.grants or []))
      ++ builtins.concatMap (role_position:
        map (publication: {
          inherit account_name;
          role_name = role_position.entry.name;
          grant = publication.entry;
          path = account_path ++ ["roles" role_position.index "grants" publication.index];
        }) (indexed_entries (role_position.entry.grants or [])))
      (indexed_entries (account_value.roles or [])))
    (builtins.attrNames (authorization_value.accounts or {}));
  grant_errors = granting_account_name: located_grant: let
    granted_resource = located_grant.grant.resource;
    resource_owner = granted_resource.owner or machine_owner;
    acknowledgement = located_grant.grant.acknowledgement or null;
    action_errors = builtins.concatMap (publication:
      if builtins.elem publication.entry granted_resource.kind.actions
      then
        if builtins.elem publication.entry (granted_resource.kind.escalations or []) && acknowledgement == null
        then [
          (error.acknowledgement_absence {
            path = located_grant.path ++ ["actions" publication.index];
            kind_name = granted_resource.kind.name;
            action_name = publication.entry;
          })
        ]
        else []
      else [
        (error.action_absence {
          path = located_grant.path ++ ["actions" publication.index];
          kind_name = granted_resource.kind.name;
          action_name = publication.entry;
        })
      ]) (indexed_entries located_grant.grant.actions);
    ownership_errors =
      if granting_account_name == null || (resource_owner.variant == "account" && resource_owner.account_name == granting_account_name)
      then []
      else [
        (error.ownership_mismatch {
          path = located_grant.path ++ ["resource"];
          resource_name = granted_resource.name;
          owner = resource_owner;
          account_name = granting_account_name;
        })
      ];
  in
    action_errors ++ ownership_errors;
in {
  inherit resource_kind_structure owner_structure resource_structure condition_structure grant_structure role_structure account_authorization_structure authorization_structure machine_owner;
  account_owner = account_name: {
    variant = "account";
    inherit account_name;
  };
  resource_kind = {
    name,
    actions,
    escalations ? [],
  }: {inherit name actions escalations;};
  resource = {
    name,
    kind,
    owner ? machine_owner,
  }: {inherit name kind owner;};
  condition = {
    presence = {variant = "presence";};
    origin_seat = {variant = "origin_seat";};
    origin_network = {variant = "origin_network";};
    authentication = policy: {
      variant = "authentication";
      inherit policy;
    };
    conjunction = conditions: {
      variant = "conjunction";
      inherit conditions;
    };
    disjunction = conditions: {
      variant = "disjunction";
      inherit conditions;
    };
    negation = negated_condition: {
      variant = "negation";
      conditions = [negated_condition];
    };
  };
  grant = granted_resource: actions: declaration: {resource = granted_resource;} // {inherit actions;} // declaration;
  role = name: grants: {inherit name grants;};
  acknowledgement.machine_authority = "machine_authority";
  errors = {
    authorization,
    path ? [],
    account_name ? null,
  }:
    map (error.prefixed_error path) (builtins.concatMap (grant_errors account_name) (located_grants authorization));
  effective_grants = {
    authorization,
    account_name,
  }:
    map (located_grant: {
      resource_name = located_grant.grant.resource.name;
      inherit (located_grant.grant) actions;
      inherit (located_grant) role_name;
    }) (builtins.filter (located_grant: located_grant.account_name == account_name) (located_grants authorization));
}
```

Create `core/account/README.md`:

```markdown
# Account

An account of a machine. Where the configuration of the machine states its `environment`, the
machine declares it and builds it; where it states none, the environment belongs to the account,
which builds and activates it without privilege.
```

Create `core/account/default.nix`:

```nix
{module_system}: environment: let
  inherit (module_system) structure type;
in
  structure.closed "account" {
    environment = structure.field (type.option environment) {default = null;};
  }
```

- [ ] **Step 4: Format, stage and run the gate**

Run: `alejandra --quiet core nix && alejandra --check core nix`
Expected: `Congratulations! Your code complies with the Alejandra style.` A first pass may leave a file that the check still refuses; then run `alejandra --quiet` once more.

Run: `git add core nix && nix flake check --print-build-logs`
Expected: exit code 0, and `evaluation> [EVALUATION] 58 cases agree with their expectation.`; where the line is missing because the gate was built before, `nix log .#checks.x86_64-linux.evaluation` shows it.

- [ ] **Step 5: Commit**

```bash
git add core nix
git commit --message "feat(core): the authority, the errors, the authentication, the permissions and the accounts of the general domain"
```

### Task 3: The composition of the general domain

**Files:**
- Create: `core/composition/{default.nix,README.md}`, `core/composition/tests/{default.nix,README.md}`
- Modify: `core/default.nix`, `core/README.md`, `nix/flake/checks/default.nix` (replace each whole)

**Interfaces:**
- Consumes: `module_system`, `authority`, `account`, `permission` and `error` of `core`.
- Produces: `core.composition { machine_extensions ? [], environment_extensions ? [] }`, which yields `{ machine; environment; account; declaration_errors; }`. An extension is `{ fields; specifications ? []; }`. `environment` is the open structure `environment` with its field `authorization` and every extension of the environment; `machine` is the open structure `machine` with its fields `accounts`, a map of the structure `account`, and `authorization`, and every extension of the machine. `declaration_errors` contains the errors of every extension, an `authority_mismatch` for a location of the other authority and an `authority_absence` for a location of a port without a marker.

- [ ] **Step 1: Write the cases first**

Create `core/composition/tests/README.md`:

```markdown
# The cases of the concept composition

Every case states a name, an outcome and its expectation, and the gate `evaluation` compares
them.
```

Create `core/composition/tests/default.nix`:

```nix
{core}: let
  inherit (core) authority composition;
  inherit (core.module_system) cost port structure type;
  bootloader_port = port {
    name = "startup.bootloader";
    adapter_cost = cost.migration;
    markers = [authority.machine_marker];
  };
  stray_port = port {
    name = "stray";
    adapter_cost = cost.activation;
  };
  domain = composition {
    environment_extensions = [{fields.bootloader = structure.field (type.option (type.adapter bootloader_port)) {default = null;};}];
    machine_extensions = [{fields.strays = structure.field (type.list (type.adapter stray_port)) {default = [];};}];
  };
in [
  {
    name = "a location of the machine in an environment is an authority mismatch, and a location without a marker an authority absence";
    outcome = domain.declaration_errors;
    expectation = [
      {
        variant = "authority_mismatch";
        structure_name = "environment";
        field_name = "bootloader";
        port_name = "startup.bootloader";
        expectation = "an account";
        finding = "the machine";
      }
      {
        variant = "authority_absence";
        structure_name = "machine";
        field_name = "strays";
        port_name = "stray";
      }
    ];
  }
  {
    name = "the machine has its accounts and its authorization beside the fields of its extensions";
    outcome = builtins.attrNames domain.machine.fields;
    expectation = ["accounts" "authorization" "strays"];
  }
]
```

Replace the whole content of `nix/flake/checks/default.nix` with:

```nix
{
  callPackage,
  lib,
}: let
  source = lib.fileset.toSource {
    root = ../../..;
    fileset = lib.fileset.unions (map (name: lib.fileset.maybeMissing (../../.. + "/${name}")) ["application" "core" "docs" "nix"]);
  };
  core = import ../../../core;
  inherit (core) module_system;
  module_system_cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit module_system;}) [
    "core/module_system/error"
    "core/module_system/cost"
    "core/module_system/type"
    "core/module_system/structure"
    "core/module_system/record"
    "core/module_system/filling"
    "core/module_system/adapter"
    "core/module_system/membership"
    "application/assembly"
  ];
  core_cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit core;}) [
    "core/authority"
    "core/authentication"
    "core/permission"
    "core/composition"
  ];
in {
  comment = callPackage ./comment {inherit source;};
  core = callPackage ./core {inherit source;};
  deadnix = callPackage ./deadnix {inherit source;};
  evaluation = callPackage ./evaluation {cases = module_system_cases ++ core_cases;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}
```

- [ ] **Step 2: Run the gate and see it fail**

Run: `git add core nix && nix flake check --print-build-logs`
Expected: exit code 1, with `error: attribute 'composition' missing`.

- [ ] **Step 3: Write the implementation**

Create `core/composition/README.md`:

```markdown
# Composition

Composes the general domain from the packages of concepts. Every extension states its `fields`
and its `specifications`. The fields of `environment_extensions` extend the open structure
`environment`, and their locations take ports with the marker of an account; the fields of
`machine_extensions` extend the open structure `machine`, beside its `accounts` and its
`authorization`, and their locations take ports with the marker of the machine. A location of the other
authority is an `authority_mismatch`, a location without a marker an `authority_absence`, and both
land in `declaration_errors`, beside the errors of every extension.
```

Create `core/composition/default.nix`:

```nix
{
  module_system,
  authority,
  account,
  permission,
  error,
}: {
  machine_extensions ? [],
  environment_extensions ? [],
}: let
  inherit (module_system) structure type;
  type_item = key: field_type: {
    inherit key;
    type = field_type;
  };
  type_children = parent:
    if parent.type.variant == "structure"
    then map (field_name: type_item "${parent.key}.${field_name}" parent.type.fields.${field_name}.type) (builtins.attrNames parent.type.fields)
    else if builtins.elem parent.type.variant ["option" "list" "map"]
    then [(type_item "${parent.key}/element" parent.type.element)]
    else [];
  structure_key = parent: field_type:
    if field_type.variant == "structure"
    then "structure:${field_type.name}"
    else parent;
  location_ports = field_key: field_type:
    map (entry: entry.type.port) (builtins.filter (entry: entry.type.variant == "adapter") (builtins.genericClosure {
      startSet = [(type_item (structure_key field_key field_type) field_type)];
      operator = parent: map (child: child // {key = structure_key child.key child.type;}) (type_children parent);
    }));
  marker_names = port: map (marker: marker.name) port.markers;
  authority_errors = {
    structure_name,
    expected_marker,
    excluded_marker,
    expectation,
    finding,
  }: fields:
    builtins.concatMap (field_name:
      builtins.concatMap (port:
        if builtins.elem expected_marker.name (marker_names port)
        then []
        else if builtins.elem excluded_marker.name (marker_names port)
        then [
          (error.authority_mismatch {
            inherit structure_name field_name expectation finding;
            port_name = port.name;
          })
        ]
        else [
          (error.authority_absence {
            inherit structure_name field_name;
            port_name = port.name;
          })
        ])
      (location_ports "field:${structure_name}.${field_name}" fields.${field_name}.type))
    (builtins.attrNames fields);
  extended_structure = base: extensions:
    builtins.foldl' (current: extension: builtins.foldl' structure.specification (structure.extension current extension.fields) (extension.specifications or [])) base extensions;
  environment =
    extended_structure (structure.open "environment" {
      authorization = structure.field permission.authorization_structure {default = {};};
    })
    environment_extensions;
  account_structure = account environment;
  machine =
    extended_structure (structure.open "machine" {
      accounts = structure.field (type.map account_structure) {default = {};};
      authorization = structure.field permission.authorization_structure {default = {};};
    })
    machine_extensions;
  environment_authority_errors = builtins.concatMap (extension:
    authority_errors {
      structure_name = "environment";
      expected_marker = authority.account_marker;
      excluded_marker = authority.machine_marker;
      expectation = "an account";
      finding = "the machine";
    }
    extension.fields)
  environment_extensions;
  machine_authority_errors = builtins.concatMap (extension:
    authority_errors {
      structure_name = "machine";
      expected_marker = authority.machine_marker;
      excluded_marker = authority.account_marker;
      expectation = "the machine";
      finding = "an account";
    }
    extension.fields)
  machine_extensions;
in {
  inherit environment machine;
  account = account_structure;
  declaration_errors = environment.declaration_errors ++ machine.declaration_errors ++ environment_authority_errors ++ machine_authority_errors;
}
```

Replace the whole content of `core/default.nix` with:

```nix
let
  module_system = import ./module_system;
  authority = import ./authority {inherit module_system;};
  error = import ./error {inherit module_system;};
  authentication = import ./authentication {inherit module_system authority;};
  permission = import ./permission {inherit module_system authentication error;};
  account = import ./account {inherit module_system;};
  composition = import ./composition {inherit module_system authority account permission error;};
in {
  inherit module_system authority error authentication permission account composition;
}
```

Replace the whole content of `core/README.md` with:

```markdown
# Core

The domain. `module_system` knows no machine; beside it, the general domain applies to every
machine: `authority`, `error`, `authentication`, `permission`, `account` and `composition`,
which composes `machine` and `environment` from the packages of concepts. `default.nix` gathers
them into the value `core`. The code below `core` reaches `builtins` alone.
```

- [ ] **Step 4: Format, stage and run the gate**

Run: `alejandra --quiet core nix && alejandra --check core nix`
Expected: `Congratulations! Your code complies with the Alejandra style.` A first pass may leave a file that the check still refuses; then run `alejandra --quiet` once more.

Run: `git add core nix && nix flake check --print-build-logs`
Expected: exit code 0, and `evaluation> [EVALUATION] 60 cases agree with their expectation.`; where the line is missing because the gate was built before, `nix log .#checks.x86_64-linux.evaluation` shows it.

- [ ] **Step 5: Commit**

```bash
git add core nix
git commit --message "feat(core): compose the machine and the environment from extensions of packages of concepts"
```

### Task 4: The assemblies of a machine and of an environment

**Files:**
- Create: `application/machine_assembly/{default.nix,README.md}`, its `tests/{default.nix,README.md}` and `tests/fixture/{default.nix,README.md}`
- Create: `application/environment_assembly/{default.nix,README.md}`, its `tests/{default.nix,README.md}`
- Modify: `nix/flake/checks/default.nix` (replace it whole)

**Interfaces:**
- Consumes: `core` and the use case `assembly`.
- Produces:
  - `import ./application/machine_assembly {inherit core;}`, a function `{ domain, configuration }`, `domain` being a value of `core.composition`. It yields `{ errors; }` with a list that is not empty, or `{ errors = []; machine; environments; }`, where `machine` is the outcome of `assembly` for the machine without the environments of its accounts, and `environments` maps every account whose environment the machine declares to the outcome of `assembly` for that environment. Its stages: the declaration errors of the domain; the errors of the value; the errors of the permissions of the machine and of every declared environment; the errors of the assembly of the machine; the errors of the assemblies of the environments, each prefixed with `["accounts" <name> "environment"]`.
  - `import ./application/environment_assembly {inherit core;}`, a function `{ domain, account_name, configuration }` for an environment its account owns, which yields the outcome of `assembly` once the declaration errors, the errors of the value and the errors of the permissions are empty.

- [ ] **Step 1: Write the cases first**

Create `application/machine_assembly/tests/fixture/README.md`:

```markdown
# Fixture

A composed domain for the cases of the assemblies of a machine and of an environment: a
bootloader of the machine, text editors of an environment with a default among them, a factor
of authentication, and resources of audio, of a container engine, of the authority of the
machine and of a tree of files that belongs to alice.
```

Create `application/machine_assembly/tests/fixture/default.nix`:

```nix
{core}: let
  inherit (core) authentication authority composition permission;
  inherit (core.module_system) adapter cost membership port structure type;
  bootloader_port = port {
    name = "startup.bootloader";
    adapter_cost = cost.migration;
    markers = [authority.machine_marker];
  };
  text_editor_port = port {
    name = "environment.text_editor";
    adapter_cost = cost.activation;
    markers = [authority.account_marker];
  };
  stray_port = port {
    name = "stray";
    adapter_cost = cost.activation;
  };
  audio_kind = permission.resource_kind {
    name = "audio";
    actions = ["use"];
  };
  container_engine_kind = permission.resource_kind {
    name = "container_engine";
    actions = ["use" "administer"];
    escalations = ["administer"];
  };
  file_tree_kind = permission.resource_kind {
    name = "file_tree";
    actions = ["read" "write"];
  };
  machine_authority_kind = permission.resource_kind {
    name = "machine_authority";
    actions = ["act"];
    escalations = ["act"];
  };
in {
  domain = composition {
    machine_extensions = [
      {fields = {bootloader = structure.field (type.option (type.adapter bootloader_port)) {default = null;};};}
    ];
    environment_extensions = [
      {
        fields = {
          text_editors = structure.field (type.list (type.adapter text_editor_port)) {default = [];};
          default_text_editor = structure.field (type.option (type.adapter text_editor_port)) {default = null;};
        };
        specifications = [
          (membership {
            name = "default text editor";
            member = "default_text_editor";
            collection = "text_editors";
          })
        ];
      }
    ];
  };
  inherit bootloader_port text_editor_port stray_port;
  grub = adapter {
    port = bootloader_port;
    name = "grub_bios";
    implementation = _: {};
  };
  zed = adapter {
    port = text_editor_port;
    name = "zed";
    implementation = _: {};
  };
  neovim = adapter {
    port = text_editor_port;
    name = "neovim";
    implementation = _: {};
  };
  passphrase = adapter {
    port = authentication.factor_port;
    name = "passphrase";
    implementation = _: {};
  };
  audio = permission.resource {
    name = "audio";
    kind = audio_kind;
  };
  docker = permission.resource {
    name = "docker";
    kind = container_engine_kind;
  };
  machine_authority = permission.resource {
    name = "machine_authority";
    kind = machine_authority_kind;
  };
  alice_public = permission.resource {
    name = "alice_public";
    kind = file_tree_kind;
    owner = permission.account_owner "alice";
  };
}
```

Create `application/machine_assembly/tests/README.md`:

```markdown
# The cases of the use case machine assembly

Every case assembles a configuration of the machine of the fixture and compares its outcome with
its expectation.
```

Create `application/machine_assembly/tests/default.nix`:

```nix
{core}: let
  inherit (core) authentication permission;
  machine_assembly = import ../. {inherit core;};
  fixture = import ./fixture {inherit core;};
  inherit (fixture) alice_public audio docker domain grub machine_authority neovim passphrase zed;
  desktop = permission.role "desktop" [
    (permission.grant audio ["use"] {condition = permission.condition.presence;})
  ];
  administration = permission.role "administration" [
    (permission.grant machine_authority ["act"] {
      condition = permission.condition.conjunction [
        permission.condition.origin_seat
        (permission.condition.authentication (authentication.factor (passphrase {})))
      ];
      acknowledgement = permission.acknowledgement.machine_authority;
    })
  ];
  complete_configuration = {
    bootloader = grub {};
    accounts = {
      clemens.environment = {
        text_editors = [(zed {}) (neovim {})];
        default_text_editor = neovim {};
      };
      alice = {};
    };
    authorization.accounts.clemens = {
      roles = [desktop administration];
      grants = [(permission.grant docker ["administer"] {acknowledgement = permission.acknowledgement.machine_authority;})];
    };
  };
  outcome = configuration:
    machine_assembly {
      inherit domain configuration;
    };
  complete_outcome = outcome complete_configuration;
  manifest_summary = manifest:
    map (entry: {
      inherit (entry) port_name adapter_name paths;
    })
    manifest;
in [
  {
    name = "a complete machine assembles without errors";
    outcome = complete_outcome.errors;
    expectation = [];
  }
  {
    name = "the machine assembles its own ports and the factors of its grants, and no selection of an environment";
    outcome = manifest_summary complete_outcome.machine.manifest;
    expectation = [
      {
        port_name = "authentication.factor";
        adapter_name = "passphrase";
        paths = [["authorization" "accounts" "clemens" "roles" 1 "grants" 0 "condition" "conditions" 1 "policy" "factor"]];
      }
      {
        port_name = "startup.bootloader";
        adapter_name = "grub_bios";
        paths = [["bootloader"]];
      }
    ];
  }
  {
    name = "an environment the machine declares assembles as a configuration of its own account";
    outcome = manifest_summary complete_outcome.environments.clemens.manifest;
    expectation = [
      {
        port_name = "environment.text_editor";
        adapter_name = "neovim";
        paths = [["default_text_editor"] ["text_editors" 1]];
      }
      {
        port_name = "environment.text_editor";
        adapter_name = "zed";
        paths = [["text_editors" 0]];
      }
    ];
  }
  {
    name = "an account without an environment owns it, so the machine assembles none for it";
    outcome = builtins.attrNames complete_outcome.environments;
    expectation = ["clemens"];
  }
  {
    name = "alice cannot state a bootloader, because her environment has no such field";
    outcome = (outcome (complete_configuration // {accounts.alice.environment.bootloader = grub {};})).errors;
    expectation = [
      {
        variant = "unknown_field";
        path = ["accounts" "alice" "environment" "bootloader"];
        structure_name = "environment";
      }
    ];
  }
  {
    name = "a default text editor that is not among the text editors is a membership absence";
    outcome =
      (outcome (complete_configuration
        // {
          accounts.clemens.environment = {
            text_editors = [(zed {})];
            default_text_editor = neovim {};
          };
        })).errors;
    expectation = [
      {
        variant = "membership_absence";
        path = ["accounts" "clemens" "environment" "default_text_editor"];
        collection_name = "text_editors";
      }
    ];
  }
  {
    name = "a grant of an escalation without its acknowledgement is an acknowledgement absence";
    outcome = (outcome (complete_configuration // {authorization.accounts.clemens.grants = [(permission.grant docker ["administer"] {})];})).errors;
    expectation = [
      {
        variant = "acknowledgement_absence";
        path = ["authorization" "accounts" "clemens" "grants" 0 "actions" 0];
        kind_name = "container_engine";
        action_name = "administer";
      }
    ];
  }
  {
    name = "an environment the machine declares grants only what its account owns";
    outcome =
      (outcome (complete_configuration
        // {
          accounts.clemens.environment = {
            authorization.accounts.alice.grants = [(permission.grant audio ["use"] {})];
          };
        })).errors;
    expectation = [
      {
        variant = "ownership_mismatch";
        path = ["accounts" "clemens" "environment" "authorization" "accounts" "alice" "grants" 0 "resource"];
        resource_name = "audio";
        owner = {variant = "machine";};
        account_name = "clemens";
      }
    ];
  }
  {
    name = "alice may grant bob a tree of files she owns";
    outcome =
      (outcome (complete_configuration
        // {
          accounts.alice.environment.authorization.accounts.bob.grants = [(permission.grant alice_public ["read"] {})];
        })).errors;
    expectation = [];
  }
]
```

Create `application/environment_assembly/tests/README.md`:

```markdown
# The cases of the use case environment assembly

Every case assembles an environment that belongs to alice and compares its outcome with its
expectation.
```

Create `application/environment_assembly/tests/default.nix`:

```nix
{core}: let
  inherit (core) permission;
  environment_assembly = import ../. {inherit core;};
  fixture = import ../../machine_assembly/tests/fixture {inherit core;};
  inherit (fixture) alice_public audio domain zed;
  outcome = configuration:
    environment_assembly {
      inherit domain configuration;
      account_name = "alice";
    };
in [
  {
    name = "alice assembles the environment she owns";
    outcome = map (entry: entry.adapter_name) (outcome {text_editors = [(zed {})];}).manifest;
    expectation = ["zed"];
  }
  {
    name = "alice grants bob a tree of files she owns";
    outcome = (outcome {authorization.accounts.bob.grants = [(permission.grant alice_public ["read" "write"] {})];}).errors;
    expectation = [];
  }
  {
    name = "alice grants nothing of the machine";
    outcome = (outcome {authorization.accounts.bob.grants = [(permission.grant audio ["use"] {})];}).errors;
    expectation = [
      {
        variant = "ownership_mismatch";
        path = ["authorization" "accounts" "bob" "grants" 0 "resource"];
        resource_name = "audio";
        owner = {variant = "machine";};
        account_name = "alice";
      }
    ];
  }
]
```

Replace the whole content of `nix/flake/checks/default.nix` with:

```nix
{
  callPackage,
  lib,
}: let
  source = lib.fileset.toSource {
    root = ../../..;
    fileset = lib.fileset.unions (map (name: lib.fileset.maybeMissing (../../.. + "/${name}")) ["application" "core" "docs" "nix"]);
  };
  core = import ../../../core;
  inherit (core) module_system;
  module_system_cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit module_system;}) [
    "core/module_system/error"
    "core/module_system/cost"
    "core/module_system/type"
    "core/module_system/structure"
    "core/module_system/record"
    "core/module_system/filling"
    "core/module_system/adapter"
    "core/module_system/membership"
    "application/assembly"
  ];
  core_cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit core;}) [
    "core/authority"
    "core/authentication"
    "core/permission"
    "core/composition"
    "application/machine_assembly"
    "application/environment_assembly"
  ];
in {
  comment = callPackage ./comment {inherit source;};
  core = callPackage ./core {inherit source;};
  deadnix = callPackage ./deadnix {inherit source;};
  evaluation = callPackage ./evaluation {cases = module_system_cases ++ core_cases;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}
```

- [ ] **Step 2: Run the gate and see it fail**

Run: `git add application nix && nix flake check --print-build-logs`
Expected: exit code 1, with `error: Path 'application/machine_assembly/default.nix' does not exist in Git repository "...".`.

- [ ] **Step 3: Write the implementation**

Create `application/machine_assembly/README.md`:

```markdown
# Machine assembly

The use case `machine_assembly` assembles the configuration of a machine, whose authority is the
machine, against the structures of a composed domain. It checks the whole value, the environments
the machine declares for its accounts included, then the permissions of the machine and of every
declared environment. It assembles the machine without those environments, and every declared
environment as a configuration of its own account, so a selection of an environment never becomes
a node of the machine. An error inside an environment retains its full path in the machine.
```

Create `application/machine_assembly/default.nix`:

```nix
{core}: {
  domain,
  configuration,
}: let
  inherit (core) error module_system permission;
  assembly = import ../assembly {inherit module_system;};
  value_errors = module_system.type.errors {
    type = domain.machine;
    value = configuration;
  };
  accounts = configuration.accounts or {};
  declared_environments = builtins.filter (account_name: (accounts.${account_name}.environment or null) != null) (builtins.attrNames accounts);
  permission_errors =
    permission.errors {
      authorization = configuration.authorization or {};
      path = ["authorization"];
    }
    ++ builtins.concatMap (account_name:
      permission.errors {
        authorization = accounts.${account_name}.environment.authorization or {};
        path = ["accounts" account_name "environment" "authorization"];
        inherit account_name;
      })
    declared_environments;
  machine_configuration = configuration // {accounts = builtins.mapAttrs (_: account_value: builtins.removeAttrs account_value ["environment"]) accounts;};
  machine_outcome = assembly {
    structure = domain.machine;
    configuration = machine_configuration;
  };
  environment_outcomes = builtins.listToAttrs (map (account_name: {
      name = account_name;
      value = assembly {
        structure = domain.environment;
        configuration = accounts.${account_name}.environment;
      };
    })
    declared_environments);
  environment_errors = builtins.concatMap (account_name: map (error.prefixed_error ["accounts" account_name "environment"]) environment_outcomes.${account_name}.errors) declared_environments;
in
  if domain.declaration_errors != []
  then {errors = domain.declaration_errors;}
  else if value_errors != []
  then {errors = value_errors;}
  else if permission_errors != []
  then {errors = permission_errors;}
  else if machine_outcome.errors != []
  then {inherit (machine_outcome) errors;}
  else if environment_errors != []
  then {errors = environment_errors;}
  else {
    errors = [];
    machine = machine_outcome;
    environments = environment_outcomes;
  }
```

Create `application/environment_assembly/README.md`:

```markdown
# Environment assembly

The use case `environment_assembly` assembles the configuration of an environment that belongs to
its account, whose authority is that account. It checks the value against the environment of a
composed domain, refuses every grant of a resource the account does not own, and assembles it.
```

Create `application/environment_assembly/default.nix`:

```nix
{core}: {
  domain,
  account_name,
  configuration,
}: let
  inherit (core) module_system permission;
  assembly = import ../assembly {inherit module_system;};
  value_errors = module_system.type.errors {
    type = domain.environment;
    value = configuration;
  };
  permission_errors = permission.errors {
    authorization = configuration.authorization or {};
    path = ["authorization"];
    inherit account_name;
  };
in
  if domain.declaration_errors != []
  then {errors = domain.declaration_errors;}
  else if value_errors != []
  then {errors = value_errors;}
  else if permission_errors != []
  then {errors = permission_errors;}
  else
    assembly {
      structure = domain.environment;
      inherit configuration;
    }
```

- [ ] **Step 4: Format, stage and run the gate**

Run: `alejandra --quiet application nix && alejandra --check application nix`
Expected: `Congratulations! Your code complies with the Alejandra style.` A first pass may leave a file that the check still refuses; then run `alejandra --quiet` once more.

Run: `git add application nix && nix flake check --print-build-logs`
Expected: exit code 0, and `evaluation> [EVALUATION] 72 cases agree with their expectation.`; where the line is missing because the gate was built before, `nix log .#checks.x86_64-linux.evaluation` shows it.

- [ ] **Step 5: Commit**

```bash
git add application nix
git commit --message "feat(assembly): assemble a machine and the environments of its accounts each under its own authority"
```

### Task 5: The architecture as built

**Files:**
- Modify: `docs/ARCHITECTURE.md`

**Interfaces:**
- Consumes: the code of the earlier tasks.
- Produces: a document whose examples are the forms the code accepts.

- [ ] **Step 1: Replace a passage**

In `docs/ARCHITECTURE.md`, replace this text:

```markdown
| `reception` | the structure of the contributions the port receives, or `null` |

The general domain adds the authority of a port: whether it belongs to the machine or to the
environment of an account.
```

with this text:

```markdown
| `reception` | the structure of the contributions the port receives, or `null` |
| `markers` | the markers the port states, as a trait of Carte names its supertraits |

The general domain declares two markers, `authority.machine_marker` and
`authority.account_marker`, and a port states the one its locations belong to: the machine or the
environment of an account.
```

- [ ] **Step 2: Replace a passage**

In `docs/ARCHITECTURE.md`, replace this text:

```markdown
  accounts.clemens.environment = cymenixos.environment {
```

with this text:

```markdown
  accounts.clemens.environment = {
```

- [ ] **Step 3: Replace a passage**

In `docs/ARCHITECTURE.md`, replace this text:

````markdown
  accounts.alice.environment = cymenixos.environment_owner.account;
}
```
````

with this text:

````markdown
  accounts.alice = {};
}
```

An account whose configuration states no environment, such as alice, owns its environment, and
builds and activates it without privilege.
````

- [ ] **Step 4: Replace a passage**

In `docs/ARCHITECTURE.md`, replace this text:

```markdown
`Machine` and `Environment` are open structures, as in Carte. A package of concepts adds fields
to them with `extend`, and every field it adds has a default: an `Option` is empty and a list is
`[]`. A value contains the fields it states and no other.
```

with this text:

```markdown
`Machine` and `Environment` are open structures, as in Carte. A package of concepts states an
extension, its fields and its specifications, and `composition` adds every extension to its
structure. Every field an extension adds has a default: an `Option` is empty and a list is `[]`.
A value contains the fields it states and no other. A location of an extension of `environment` takes
only ports with the marker of an account, and a location of an extension of `machine` only ports with
the marker of the machine.
```

- [ ] **Step 5: Replace a passage**

In `docs/ARCHITECTURE.md`, replace this text:

```markdown
unlock = core.unlock.conjunction [
  (adapters.unlock_factor.passphrase {})
  (adapters.unlock_factor.fido2 { credential = "..."; })
];
recovery = adapters.unlock_factor.passphrase { slot = "recovery"; };
```

with this text:

```markdown
unlock = authentication.conjunction [
  (authentication.factor (adapters.authentication_factor.passphrase {}))
  (authentication.factor (adapters.authentication_factor.fido2 {credential = "...";}))
];
recovery = authentication.factor (adapters.authentication_factor.passphrase {slot = "recovery";});
```

- [ ] **Step 6: Replace a passage**

In `docs/ARCHITECTURE.md`, replace this text:

```markdown
| `Condition` | a specification, combined with `&`, `\|` and `!` |
```

with this text:

```markdown
| `Condition` | a specification, combined with `conjunction`, `disjunction` and `negation` |
```

- [ ] **Step 7: Replace a passage**

In `docs/ARCHITECTURE.md`, replace this text:

```markdown
| `origin.seat`, `origin.network` | whether the principal acts from a seat of the machine or over the network |
| `authentication policy` | a confirmation through a policy of factors, the same factors as those of the unlock |
```

with this text:

```markdown
| `origin_seat`, `origin_network` | whether the principal acts from a seat of the machine or over the network |
| `authentication` | a confirmation through a policy of factors, the same factors as those of the unlock |
| `conjunction`, `disjunction`, `negation` | every, any, or none of the conditions it names |
```

- [ ] **Step 8: Replace a passage**

In `docs/ARCHITECTURE.md`, replace this text:

````markdown
```nix
authorization = {
  roles.desktop = [
    (grant resources.graphics [ actions.use ])
    (grant resources.audio [ actions.use ] { condition = condition.presence; })
    (grant resources.game_controller [ actions.use ] { condition = condition.presence; })
    (grant resources.removable_storage [ actions.mount actions.unmount ] { condition = condition.presence; })
    (grant resources.power [ actions.suspend actions.reboot actions.power_off ] { condition = condition.presence; })
  ];
  roles.administration = [
    (grant resources.machine_authority [ actions.act ] {
      condition = condition.origin.seat & condition.authentication (unlock.conjunction [ factor.passphrase factor.fido2 ]); })
  ];
  accounts.clemens = { roles = [ roles.desktop roles.administration ];
    grants = [ (grant resources.container_engine [ actions.administer ] { acknowledgement = escalation.machine_authority; }) ]; };
  accounts.alice = { roles = [ roles.desktop ]; };
};
```
````

with this text:

````markdown
```nix
desktop = permission.role "desktop" [
  (permission.grant resources.graphics ["use"] {})
  (permission.grant resources.audio ["use"] {condition = permission.condition.presence;})
  (permission.grant resources.game_controller ["use"] {condition = permission.condition.presence;})
  (permission.grant resources.removable_storage ["mount" "unmount"] {condition = permission.condition.presence;})
  (permission.grant resources.power ["suspend" "reboot" "power_off"] {condition = permission.condition.presence;})
];
administration = permission.role "administration" [
  (permission.grant resources.machine_authority ["act"] {
    condition = permission.condition.conjunction [
      permission.condition.origin_seat
      (permission.condition.authentication (authentication.conjunction [
        (authentication.factor (adapters.authentication_factor.passphrase {}))
        (authentication.factor (adapters.authentication_factor.fido2 {}))
      ]))
    ];
    acknowledgement = permission.acknowledgement.machine_authority;
  })
];
authorization.accounts = {
  clemens = {
    roles = [desktop administration];
    grants = [(permission.grant resources.container_engine ["administer"] {acknowledgement = permission.acknowledgement.machine_authority;})];
  };
  alice.roles = [desktop];
};
```
````

- [ ] **Step 9: Run the gate**

Run: `git add docs/ARCHITECTURE.md && nix flake check --print-build-logs`
Expected: exit code 0; the gate `word` reads the changed document too.

- [ ] **Step 10: Commit**

```bash
git add docs/ARCHITECTURE.md
git commit --message "docs: state the markers, the composition and the permissions as the general domain builds them"
```

## After this plan

M3 follows in a plan of its own: a machine in QEMU that starts through `grub_bios`, `linux`, an initramfs of its own with the executor in Rust, `runit` and `eudev` to the prompt `login:`, which the gate `boot` reads on the serial console.
