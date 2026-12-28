use alloc::vec::Vec;

use crate::device::Device;
use crate::server_address::ServerAddress;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ConfigurationParts {
    pub servers: Vec<ServerAddress>,
    pub devices: Vec<Device>,
}
