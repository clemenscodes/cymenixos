#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct BootNumberParts {
    pub flavor_byte: u8,
    pub ordinal: usize,
}
