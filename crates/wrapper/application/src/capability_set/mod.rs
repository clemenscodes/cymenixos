#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct CapabilitySet {
    bits: u64,
}

impl From<u64> for CapabilitySet {
    fn from(bits: u64) -> Self {
        Self { bits }
    }
}

impl CapabilitySet {
    #[must_use]
    pub fn bits(&self) -> u64 {
        self.bits
    }
}
