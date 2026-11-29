#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum IdentifierSource {
    Allocation,
    Fixed { number: u32 },
}
