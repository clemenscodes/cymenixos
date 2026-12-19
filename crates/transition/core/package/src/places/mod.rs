use std::collections::BTreeMap;

use crate::place::PackagePlace;
use crate::rewriting::REWRITING_REVISION;

const SEPARATOR: char = '/';

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackagePlaces {
    revision: u32,
    places: BTreeMap<String, PackagePlace>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackagePlacesParts {
    pub revision: u32,
    pub places: BTreeMap<String, PackagePlace>,
}

impl Default for PackagePlaces {
    fn default() -> Self {
        Self::from(BTreeMap::new())
    }
}

impl From<BTreeMap<String, PackagePlace>> for PackagePlaces {
    fn from(places: BTreeMap<String, PackagePlace>) -> Self {
        Self {
            revision: REWRITING_REVISION,
            places,
        }
    }
}

impl From<PackagePlacesParts> for PackagePlaces {
    fn from(parts: PackagePlacesParts) -> Self {
        let PackagePlacesParts { revision, places } = parts;
        Self { revision, places }
    }
}

impl PackagePlaces {
    #[must_use]
    pub fn revision(&self) -> u32 {
        self.revision
    }

    #[must_use]
    pub fn places(&self) -> &BTreeMap<String, PackagePlace> {
        &self.places
    }

    #[must_use]
    pub fn maybe_place(&self, source: &str) -> Option<&PackagePlace> {
        self.places.get(source)
    }

    #[must_use]
    pub fn maybe_store_path(&self, path: &str) -> Option<String> {
        let mut normal_path = path.to_owned();
        while normal_path.contains("//") {
            normal_path = normal_path.replace("//", "/");
        }
        self.places.iter().find_map(|(source, place)| {
            let remainder = normal_path.strip_prefix(place.path().as_str())?;
            let is_within_place = remainder.is_empty() || remainder.starts_with(SEPARATOR);
            is_within_place.then(|| format!("{source}{remainder}"))
        })
    }

    #[must_use]
    pub fn maybe_hierarchy_path(&self, path: &str) -> Option<String> {
        self.places.iter().find_map(|(source, place)| {
            let remainder = path.strip_prefix(source.as_str())?;
            let is_within_package = remainder.is_empty() || remainder.starts_with(SEPARATOR);
            is_within_package.then(|| format!("{}{remainder}", place.path()))
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::digest::PackageDigest;
    use crate::place::PackagePlaceParts;

    fn places_factory() -> PackagePlaces {
        let place = PackagePlace::from(PackagePlaceParts {
            digest: PackageDigest::from(&[0_u8; 32]),
            name: "coreutils-9.12".to_owned(),
        });
        PackagePlaces::from(BTreeMap::from([(
            "/nix/store/a-coreutils-9.12".to_owned(),
            place,
        )]))
    }

    #[test]
    fn a_path_below_a_package_lands_below_its_place_in_the_hierarchy() {
        let places = places_factory();

        let program = places.maybe_hierarchy_path("/nix/store/a-coreutils-9.12/bin/ls");
        let package = places.maybe_hierarchy_path("/nix/store/a-coreutils-9.12");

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
    fn a_path_of_a_neighbour_package_or_of_the_hierarchy_has_no_place() {
        let places = places_factory();

        let neighbour = places.maybe_hierarchy_path("/nix/store/a-coreutils-9.12-man/share");
        let hierarchy = places.maybe_hierarchy_path("/usr/share/zoneinfo");

        assert_eq!(neighbour, None);
        assert_eq!(hierarchy, None);
    }

    #[test]
    fn a_padded_path_of_a_place_names_its_source_in_the_store() {
        let place = PackagePlace::from(crate::place::PackagePlaceParts {
            digest: PackageDigest::from(&[0_u8; 32]),
            name: "closure-info".to_owned(),
        });
        let padded_path = place.path().replacen("/usr/lib/", "/usr/lib///", 1);
        let places = PackagePlaces::from(BTreeMap::from([(
            "/nix/store/00000000000000000000000000000001-closure-info".to_owned(),
            place,
        )]));

        let maybe_store_path = places.maybe_store_path(&format!("{padded_path}/registration"));

        assert_eq!(
            maybe_store_path.as_deref(),
            Some("/nix/store/00000000000000000000000000000001-closure-info/registration")
        );
    }
}
