# Layer

Refuses a crate that crosses the layers of its family. A family is a bounded context, the
directory `crates/<family>` around the four layers, and its core is private to it.

- Only the application and the cores of a family name a core of it. No other crate names it in any
  section of its manifest, the dependencies of its tests among them.
- A core or an application depends in production on no crate but the cores of its own family and
  `domain_driven_design_application`. What needs another crate is an adapter that fills a port of
  the application.
- A core or an application depends on no crate of an outer layer.
- The `src/lib.rs` of a core states `#![no_std]`.
- Every crate has a layer in its path: `core`, `application`, `infrastructure` or `presentation`.

`layer_judgment.py` reads the manifests of the workspace, and `layer_cases.py` proves every refusal
over a workspace of its own before the gate judges the crates.
