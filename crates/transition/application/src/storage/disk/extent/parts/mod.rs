#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct ExtentParts {
    pub start: u64,
    pub sector_count: u64,
}
