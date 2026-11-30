use lighting_core_lighting::zone_size::ZoneSize;
use lighting_core_lighting::zone_size::parts::ZoneSizeParts;
use serde::Deserialize;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct ZoneDocument {
    name: String,
    size: u32,
}

impl From<ZoneDocument> for ZoneSize {
    fn from(document: ZoneDocument) -> Self {
        let ZoneDocument { name, size } = document;
        Self::from(ZoneSizeParts { name, size })
    }
}
