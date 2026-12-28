pub mod controller_document;
pub mod look_document;
pub mod looks_document;
pub mod zone_document;

use lighting_application::controller_identity::ControllerIdentity;
use lighting_application::device::Device;
use lighting_application::device::parts::DeviceParts;
use lighting_application::look::Look;
use lighting_application::value_error::ValueError;
use lighting_application::zone_size::ZoneSize;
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
    type Error = ValueError;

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
