use std::collections::BTreeMap;

use transition_core_package::locations;

use crate::package::location::PackageLocation;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct PackageLocations {
    locations: locations::PackageLocations,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackageLocationsParts {
    pub revision: u32,
    pub locations: BTreeMap<String, PackageLocation>,
}

impl From<BTreeMap<String, PackageLocation>> for PackageLocations {
    fn from(table: BTreeMap<String, PackageLocation>) -> Self {
        let core_table: BTreeMap<String, _> = table
            .into_iter()
            .map(|(source, location)| (source, location.into()))
            .collect();
        let locations = locations::PackageLocations::from(core_table);
        Self { locations }
    }
}

impl From<PackageLocationsParts> for PackageLocations {
    fn from(parts: PackageLocationsParts) -> Self {
        let PackageLocationsParts {
            revision,
            locations: table,
        } = parts;
        let core_parts = locations::PackageLocationsParts {
            revision,
            locations: table
                .into_iter()
                .map(|(source, location)| (source, location.into()))
                .collect(),
        };
        let locations = locations::PackageLocations::from(core_parts);
        Self { locations }
    }
}

impl PackageLocations {
    #[must_use]
    pub fn revision(&self) -> u32 {
        self.locations.revision()
    }

    #[must_use]
    pub fn locations(&self) -> BTreeMap<String, PackageLocation> {
        self.locations
            .locations()
            .iter()
            .map(|(source, location)| (source.clone(), PackageLocation::from(location.clone())))
            .collect()
    }

    #[must_use]
    pub fn maybe_location(&self, source: &str) -> Option<PackageLocation> {
        self.locations
            .maybe_location(source)
            .cloned()
            .map(PackageLocation::from)
    }

    #[must_use]
    pub fn maybe_store_path(&self, path: &str) -> Option<String> {
        self.locations.maybe_store_path(path)
    }

    #[must_use]
    pub fn maybe_hierarchy_path(&self, path: &str) -> Option<String> {
        self.locations.maybe_hierarchy_path(path)
    }
}
