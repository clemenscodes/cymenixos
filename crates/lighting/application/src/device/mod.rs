pub mod parts;

use lighting_core_lighting::device;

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

impl From<Device> for device::Device {
    fn from(device: Device) -> Self {
        let Device {
            identity,
            illumination,
            darkness,
            zone_sizes,
        } = device;
        Self::from(device::parts::DeviceParts {
            identity: identity.into(),
            illumination: illumination.into(),
            darkness: darkness.map(Into::into),
            zone_sizes: zone_sizes.into_iter().map(Into::into).collect(),
        })
    }
}
