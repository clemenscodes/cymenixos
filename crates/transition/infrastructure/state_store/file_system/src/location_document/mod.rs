use std::collections::BTreeMap;

use serde::Deserialize;
use serde::Serialize;
use transition_application::package::digest::PackageDigest;
use transition_application::package::location::PackageLocation;
use transition_application::package::location::PackageLocationParts;
use transition_application::package::rewriting::REWRITING_REVISION;

use crate::Error;
use crate::error::parts::ErrorParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize, Serialize)]
#[serde(deny_unknown_fields)]
pub struct LocationDocument {
    digest: String,
    name: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize, Serialize)]
#[serde(untagged)]
pub enum LocationsDocument {
    Revised {
        revision: u32,
        locations: BTreeMap<String, LocationDocument>,
    },
    Original(BTreeMap<String, LocationDocument>),
}

impl Default for LocationsDocument {
    fn default() -> Self {
        Self::Revised {
            revision: REWRITING_REVISION,
            locations: BTreeMap::new(),
        }
    }
}

impl From<&PackageLocation> for LocationDocument {
    fn from(location: &PackageLocation) -> Self {
        Self {
            digest: location.digest().text().to_owned(),
            name: location.name().to_owned(),
        }
    }
}

impl TryFrom<LocationDocument> for PackageLocation {
    type Error = Error;

    fn try_from(document: LocationDocument) -> Result<Self, Self::Error> {
        let LocationDocument { digest, name } = document;
        let package_digest = PackageDigest::try_from(digest.as_str()).map_err(|source| {
            Error::from(ErrorParts {
                path: name.clone(),
                description: source.to_string(),
            })
        })?;
        Ok(Self::from(PackageLocationParts {
            digest: package_digest,
            name,
        }))
    }
}
