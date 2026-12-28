use transition_core_package::location;

use crate::package::digest::PackageDigest;
use crate::package::value_error::ValueError;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackageLocation {
    location: location::PackageLocation,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackageLocationParts {
    pub digest: PackageDigest,
    pub name: String,
}

impl From<PackageLocationParts> for PackageLocation {
    fn from(parts: PackageLocationParts) -> Self {
        let PackageLocationParts { digest, name } = parts;
        let core_parts = location::PackageLocationParts {
            digest: digest.into(),
            name,
        };
        let location = location::PackageLocation::from(core_parts);
        Self { location }
    }
}

impl PackageLocation {
    #[must_use]
    pub fn digest(&self) -> PackageDigest {
        PackageDigest::from(self.location.digest().clone())
    }

    #[must_use]
    pub fn name(&self) -> &str {
        self.location.name()
    }

    #[must_use]
    pub fn directory_name(&self) -> String {
        self.location.directory_name()
    }

    #[must_use]
    pub fn path(&self) -> String {
        self.location.path()
    }

    pub fn try_padded_path(&self, length: usize) -> Result<String, ValueError> {
        self.location
            .try_padded_path(length)
            .map_err(ValueError::from)
    }
}

impl From<PackageLocation> for location::PackageLocation {
    fn from(value: PackageLocation) -> Self {
        value.location
    }
}

impl From<location::PackageLocation> for PackageLocation {
    fn from(location: location::PackageLocation) -> Self {
        Self { location }
    }
}
