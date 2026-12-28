use alloc::vec::Vec;

use crate::controller_identity::ControllerIdentity;
use crate::look::Look;
use crate::zone_size::ZoneSize;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DeviceParts {
    pub identity: ControllerIdentity,
    pub illumination: Look,
    pub darkness: Option<Look>,
    pub zone_sizes: Vec<ZoneSize>,
}
