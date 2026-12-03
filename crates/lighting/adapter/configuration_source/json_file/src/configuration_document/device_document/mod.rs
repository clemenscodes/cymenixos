pub mod controller_document;
pub mod look_document;
pub mod looks_document;
pub mod zone_document;

use lighting_core_lighting::Error;
use lighting_core_lighting::controller_identity::ControllerIdentity;
use lighting_core_lighting::device::Device;
use lighting_core_lighting::device::parts::DeviceParts;
use lighting_core_lighting::look::Look;
use lighting_core_lighting::zone_size::ZoneSize;
use serde::Deserialize;

use controller_document::ControllerDocument;
use looks_document::LooksDocument;
use zone_document::ZoneDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct DeviceDocument {
    controller: ControllerDocument,
    looks: LooksDocument,
    zones: Vec<ZoneDocument>,
}

impl TryFrom<DeviceDocument> for Device {
    type Error = Error;

    fn try_from(document: DeviceDocument) -> Result<Self, Self::Error> {
        let DeviceDocument {
            controller,
            looks,
            zones,
        } = document;
        let illumination = looks.illumination().clone();
        let darkness = looks.maybe_darkness().cloned();
        let parts = DeviceParts {
            identity: ControllerIdentity::from(controller),
            illumination: Look::try_from(illumination)?,
            darkness: darkness.map(Look::try_from).transpose()?,
            zone_sizes: zones.into_iter().map(ZoneSize::from).collect(),
        };
        Ok(Self::from(parts))
    }
}
