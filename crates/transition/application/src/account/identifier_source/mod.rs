#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum IdentifierSource {
    Allocation,
    ServiceAllocation,
    Fixed { identifier: u32 },
}
