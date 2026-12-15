use std::collections::BTreeMap;

use serde::Deserialize;
use serde::Serialize;
use transition_core_package::digest::PackageDigest;
use transition_core_package::place::PackagePlace;
use transition_core_package::place::PackagePlaceParts;
use transition_core_package::rewriting::REWRITING_REVISION;

use crate::Error;
use crate::error::parts::ErrorParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize, Serialize)]
#[serde(deny_unknown_fields)]
pub struct PlaceDocument {
    digest: String,
    name: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize, Serialize)]
#[serde(untagged)]
pub enum PlacesDocument {
    Revised {
        revision: u32,
        places: BTreeMap<String, PlaceDocument>,
    },
    Original(BTreeMap<String, PlaceDocument>),
}

impl Default for PlacesDocument {
    fn default() -> Self {
        Self::Revised {
            revision: REWRITING_REVISION,
            places: BTreeMap::new(),
        }
    }
}

impl From<&PackagePlace> for PlaceDocument {
    fn from(place: &PackagePlace) -> Self {
        Self {
            digest: place.digest().text().to_owned(),
            name: place.name().to_owned(),
        }
    }
}

impl TryFrom<PlaceDocument> for PackagePlace {
    type Error = Error;

    fn try_from(document: PlaceDocument) -> Result<Self, Self::Error> {
        let PlaceDocument { digest, name } = document;
        let package_digest = PackageDigest::try_from(digest.as_str()).map_err(|source| {
            Error::from(ErrorParts {
                path: name.clone(),
                description: source.to_string(),
            })
        })?;
        Ok(Self::from(PackagePlaceParts {
            digest: package_digest,
            name,
        }))
    }
}
