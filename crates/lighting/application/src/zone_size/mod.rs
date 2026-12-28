pub mod parts;

use lighting_core_lighting::zone_size;

use parts::ZoneSizeParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ZoneSize {
    name: String,
    size: u32,
}

impl From<ZoneSizeParts> for ZoneSize {
    fn from(parts: ZoneSizeParts) -> Self {
        let ZoneSizeParts { name, size } = parts;
        Self { name, size }
    }
}

impl ZoneSize {
    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    #[must_use]
    pub fn size(&self) -> u32 {
        self.size
    }
}

impl From<ZoneSize> for zone_size::ZoneSize {
    fn from(zone_size: ZoneSize) -> Self {
        let ZoneSize { name, size } = zone_size;
        Self::from(zone_size::parts::ZoneSizeParts { name, size })
    }
}
