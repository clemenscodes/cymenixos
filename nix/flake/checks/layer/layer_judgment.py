import pathlib
import sys
import tomllib

layers = ("core", "application", "infrastructure", "presentation")
inner_layers = ("core", "application")
building_blocks = "domain_driven_design_application"
attribute = "#![no_std]"


class Crate:
    def __init__(self, root, directory):
        path = root / directory
        self.directory = directory
        self.manifest = tomllib.loads((path / "Cargo.toml").read_text())
        self.name = self.manifest["package"]["name"]
        library = path / "src/lib.rs"
        self.library = library.read_text() if library.exists() else None
        segments = pathlib.PurePath(directory).parts
        positions = [
            position
            for position, segment in enumerate(segments)
            if segment in layers
        ]
        self.layer = segments[positions[-1]] if positions else None
        self.context = segments[: positions[-1]] if positions else segments

    def dependencies(self):
        tables = [self.manifest, *self.manifest.get("target", {}).values()]
        for table in tables:
            for kind in ("dependencies", "build-dependencies"):
                for name in table.get(kind, {}):
                    yield name, True
            for name in table.get("dev-dependencies", {}):
                yield name, False


def judge_dependency(crate, name, production, target):
    if target is not None and target.layer == "core":
        if target.context != crate.context:
            return f"reaches the core {name} of another family"
        if crate.layer not in inner_layers:
            return f"reaches the core {name}, which its application alone names"
        return None
    if crate.layer not in inner_layers or not production:
        return None
    if target is not None and target.layer is not None:
        if layers.index(target.layer) > layers.index(crate.layer):
            return f"depends on {name}, a crate of an outer layer"
    if name == building_blocks:
        return None
    return f"depends on the foreign crate {name}"


def judge_crate(crate, crates):
    if crate.layer is None:
        yield "has no layer in its path"
        return
    for name, production in crate.dependencies():
        finding = judge_dependency(crate, name, production, crates.get(name))
        if finding is not None:
            yield finding
    if crate.layer == "core" and attribute not in (crate.library or ""):
        yield f"is a core whose src/lib.rs lacks {attribute}"


def judge_workspace(root):
    manifest = tomllib.loads((root / "Cargo.toml").read_text())
    members = manifest["workspace"]["members"]
    crates = [Crate(root, directory) for directory in members]
    names = {crate.name: crate for crate in crates}
    return [
        f"{crate.directory}: {finding}"
        for crate in crates
        for finding in judge_crate(crate, names)
    ]


if __name__ == "__main__":
    findings = judge_workspace(pathlib.Path(sys.argv[1]))
    for finding in findings:
        print(f"error: layer: {finding}")
    sys.exit(1 if findings else 0)
