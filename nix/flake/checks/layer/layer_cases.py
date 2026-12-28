import pathlib
import sys
import tempfile

import layer_judgment

ledger_core = "crates/ledger/core/entry"
ledger_application = "crates/ledger/application"
ledger_adapter = "crates/ledger/infrastructure/clock/standard"
ledger_program = "crates/ledger/presentation/command_line"
garden_core = "crates/garden/core/plant"
garden_application = "crates/garden/application"


def crate_name(directory):
    return "_".join(pathlib.PurePath(directory).parts[1:])


def workspace(alteration):
    manifests = {
        ledger_core: {"dependencies": ["domain_driven_design_application"]},
        ledger_application: {
            "dependencies": [
                crate_name(ledger_core),
                "domain_driven_design_application",
            ],
            "dev-dependencies": ["proptest"],
        },
        ledger_adapter: {
            "dependencies": [crate_name(ledger_application), "rustix"]
        },
        ledger_program: {
            "dependencies": [
                crate_name(ledger_application),
                crate_name(ledger_adapter),
                "clap",
            ]
        },
        garden_core: {"dependencies": []},
        garden_application: {"dependencies": [crate_name(garden_core)]},
    }
    for directory, sections in alteration.items():
        manifests[directory] = {**manifests.get(directory, {}), **sections}
    return manifests


def write_workspace(root, manifests, library):
    members = ", ".join(f'"{directory}"' for directory in manifests)
    (root / "Cargo.toml").write_text(f"[workspace]\nmembers = [{members}]\n")
    for directory, sections in manifests.items():
        source = root / directory / "src"
        source.mkdir(parents=True)
        (source / "lib.rs").write_text(library)
        lines = ["[package]", f'name = "{crate_name(directory)}"']
        for section, names in sections.items():
            lines.append(f"[{section}]")
            lines.extend(f"{name}.workspace = true" for name in names)
        (root / directory / "Cargo.toml").write_text("\n".join(lines))


def findings(alteration, library="#![no_std]\n"):
    with tempfile.TemporaryDirectory() as directory:
        root = pathlib.Path(directory)
        write_workspace(root, workspace(alteration), library)
        return layer_judgment.judge_workspace(root)


ledger_core_name = crate_name(ledger_core)
own_core_finding = (
    f"reaches the core {ledger_core_name}, which its application alone names"
)
foreign_core_finding = f"reaches the core {ledger_core_name} of another family"
cases = {
    "a workspace whose layers are apart": ({}, []),
    "a core beside another core of its family": (
        {"crates/ledger/core/sum": {"dependencies": [ledger_core_name]}},
        [],
    ),
    "an adapter that names the core of its family": (
        {ledger_adapter: {"dependencies": [ledger_core_name]}},
        [f"{ledger_adapter}: {own_core_finding}"],
    ),
    "a test of an adapter that names the core of its family": (
        {ledger_adapter: {"dev-dependencies": [ledger_core_name]}},
        [f"{ledger_adapter}: {own_core_finding}"],
    ),
    "a presentation that names the core of its family": (
        {ledger_program: {"dependencies": [ledger_core_name]}},
        [f"{ledger_program}: {own_core_finding}"],
    ),
    "an application that names the core of another family": (
        {garden_application: {"dependencies": [ledger_core_name]}},
        [f"{garden_application}: {foreign_core_finding}"],
    ),
    "a core that names the core of another family": (
        {garden_core: {"dependencies": [ledger_core_name]}},
        [f"{garden_core}: {foreign_core_finding}"],
    ),
    "a test of an application that names the core of another family": (
        {garden_application: {"dev-dependencies": [ledger_core_name]}},
        [f"{garden_application}: {foreign_core_finding}"],
    ),
    "a core that depends on a foreign crate": (
        {ledger_core: {"dependencies": ["serde"]}},
        [f"{ledger_core}: depends on the foreign crate serde"],
    ),
    "an application that depends on a foreign crate": (
        {garden_application: {"dependencies": ["serde"]}},
        [f"{garden_application}: depends on the foreign crate serde"],
    ),
    "an application that builds with a foreign crate": (
        {garden_application: {"build-dependencies": ["cc"]}},
        [f"{garden_application}: depends on the foreign crate cc"],
    ),
    "an application that depends on a foreign crate for one system": (
        {garden_application: {'target."cfg(unix)".dependencies': ["libc"]}},
        [f"{garden_application}: depends on the foreign crate libc"],
    ),
    "an application that depends on the application of another family": (
        {garden_application: {"dependencies": ["ledger_application"]}},
        [
            f"{garden_application}: "
            "depends on the foreign crate ledger_application"
        ],
    ),
    "a core that depends on its application": (
        {ledger_core: {"dependencies": ["ledger_application"]}},
        [
            f"{ledger_core}: "
            "depends on ledger_application, a crate of an outer layer"
        ],
    ),
    "a crate outside every layer": (
        {"crates/ledger/tools": {"dependencies": []}},
        ["crates/ledger/tools: has no layer in its path"],
    ),
}
library_finding = "is a core whose src/lib.rs lacks #![no_std]"
library_cases = {
    "a core with the standard library": (
        "",
        [
            f"{ledger_core}: {library_finding}",
            f"{garden_core}: {library_finding}",
        ],
    ),
}


def expect(name, reading, expectation):
    if reading != expectation:
        print(f"error: layer: {name}: {reading}, not {expectation}")
        sys.exit(1)


for name, (alteration, expectation) in cases.items():
    expect(name, findings(alteration), expectation)
for name, (library, expectation) in library_cases.items():
    expect(name, findings({}, library), expectation)
