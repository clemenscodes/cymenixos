#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct PacketParts {
    pub device_index: u32,
    pub code: u32,
    pub payload: Vec<u8>,
}
