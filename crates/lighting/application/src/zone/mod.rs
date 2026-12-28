pub mod parts;

use lighting_core_lighting::zone;

use parts::ZoneParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Zone {
    name: String,
    size: u32,
}

impl From<ZoneParts> for Zone {
    fn from(parts: ZoneParts) -> Self {
        let ZoneParts { name, size } = parts;
        Self { name, size }
    }
}

impl Zone {
    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    #[must_use]
    pub fn size(&self) -> u32 {
        self.size
    }
}

impl From<Zone> for zone::Zone {
    fn from(zone: Zone) -> Self {
        let Zone { name, size } = zone;
        Self::from(zone::parts::ZoneParts { name, size })
    }
}
