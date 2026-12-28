use alloc::borrow::ToOwned;
use alloc::collections::BTreeMap;
use alloc::format;
use alloc::string::String;

use crate::location::PackageLocation;
use crate::rewriting::REWRITING_REVISION;

const SEPARATOR: char = '/';

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackageLocations {
    revision: u32,
    locations: BTreeMap<String, PackageLocation>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackageLocationsParts {
    pub revision: u32,
    pub locations: BTreeMap<String, PackageLocation>,
}

impl Default for PackageLocations {
    fn default() -> Self {
        Self::from(BTreeMap::new())
    }
}

impl From<BTreeMap<String, PackageLocation>> for PackageLocations {
    fn from(locations: BTreeMap<String, PackageLocation>) -> Self {
        Self {
            revision: REWRITING_REVISION,
            locations,
        }
    }
}

impl From<PackageLocationsParts> for PackageLocations {
    fn from(parts: PackageLocationsParts) -> Self {
        let PackageLocationsParts {
            revision,
            locations,
        } = parts;
        Self {
            revision,
            locations,
        }
    }
}

impl PackageLocations {
    #[must_use]
    pub fn revision(&self) -> u32 {
        self.revision
    }

    #[must_use]
    pub fn locations(&self) -> &BTreeMap<String, PackageLocation> {
        &self.locations
    }

    #[must_use]
    pub fn maybe_location(&self, source: &str) -> Option<&PackageLocation> {
        self.locations.get(source)
    }

    #[must_use]
    pub fn maybe_store_path(&self, path: &str) -> Option<String> {
        let mut normal_path = path.to_owned();
        while normal_path.contains("//") {
            normal_path = normal_path.replace("//", "/");
        }
        self.locations.iter().find_map(|(source, location)| {
            let remainder = normal_path.strip_prefix(location.path().as_str())?;
            let is_within_location = remainder.is_empty() || remainder.starts_with(SEPARATOR);
            is_within_location.then(|| format!("{source}{remainder}"))
        })
    }

    #[must_use]
    pub fn maybe_hierarchy_path(&self, path: &str) -> Option<String> {
        self.locations.iter().find_map(|(source, location)| {
            let remainder = path.strip_prefix(source.as_str())?;
            let is_within_package = remainder.is_empty() || remainder.starts_with(SEPARATOR);
            is_within_package.then(|| format!("{}{remainder}", location.path()))
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::digest::PackageDigest;
    use crate::location::PackageLocationParts;

    fn locations_factory() -> PackageLocations {
        let location = PackageLocation::from(PackageLocationParts {
            digest: PackageDigest::from(&[0_u8; 32]),
            name: "coreutils-9.12".to_owned(),
        });
        PackageLocations::from(BTreeMap::from([(
            "/nix/store/a-coreutils-9.12".to_owned(),
            location,
        )]))
    }

    #[test]
    fn a_path_below_a_package_lands_below_its_location_in_the_hierarchy() {
        let locations = locations_factory();

        let program = locations.maybe_hierarchy_path("/nix/store/a-coreutils-9.12/bin/ls");
        let package = locations.maybe_hierarchy_path("/nix/store/a-coreutils-9.12");

        assert_eq!(
            program.as_deref(),
            Some("/usr/lib/00000000000000000000000000000000-coreutils-9.12/bin/ls")
        );
        assert_eq!(
            package.as_deref(),
            Some("/usr/lib/00000000000000000000000000000000-coreutils-9.12")
        );
    }

    #[test]
    fn a_path_of_a_neighbour_package_or_of_the_hierarchy_has_no_location() {
        let locations = locations_factory();

        let neighbour = locations.maybe_hierarchy_path("/nix/store/a-coreutils-9.12-man/share");
        let hierarchy = locations.maybe_hierarchy_path("/usr/share/zoneinfo");

        assert_eq!(neighbour, None);
        assert_eq!(hierarchy, None);
    }

    #[test]
    fn a_padded_path_of_a_location_names_its_source_in_the_store() {
        let location = PackageLocation::from(crate::location::PackageLocationParts {
            digest: PackageDigest::from(&[0_u8; 32]),
            name: "closure-info".to_owned(),
        });
        let padded_path = location.path().replacen("/usr/lib/", "/usr/lib///", 1);
        let locations = PackageLocations::from(BTreeMap::from([(
            "/nix/store/00000000000000000000000000000001-closure-info".to_owned(),
            location,
        )]));

        let maybe_store_path = locations.maybe_store_path(&format!("{padded_path}/registration"));

        assert_eq!(
            maybe_store_path.as_deref(),
            Some("/nix/store/00000000000000000000000000000001-closure-info/registration")
        );
    }
}
