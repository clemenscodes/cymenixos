pub mod parts;

use alloc::vec::Vec;

use crate::controller_identity::ControllerIdentity;
use crate::look::Look;
use crate::zone_size::ZoneSize;
use parts::DeviceParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Device {
    identity: ControllerIdentity,
    illumination: Look,
    darkness: Option<Look>,
    zone_sizes: Vec<ZoneSize>,
}

impl From<DeviceParts> for Device {
    fn from(parts: DeviceParts) -> Self {
        let DeviceParts {
            identity,
            illumination,
            darkness,
            zone_sizes,
        } = parts;
        Self {
            identity,
            illumination,
            darkness,
            zone_sizes,
        }
    }
}

impl Device {
    #[must_use]
    pub fn identity(&self) -> &ControllerIdentity {
        &self.identity
    }

    #[must_use]
    pub fn illumination(&self) -> &Look {
        &self.illumination
    }

    #[must_use]
    pub fn maybe_darkness(&self) -> Option<&Look> {
        self.darkness.as_ref()
    }

    #[must_use]
    pub fn zone_sizes(&self) -> &[ZoneSize] {
        &self.zone_sizes
    }
}
