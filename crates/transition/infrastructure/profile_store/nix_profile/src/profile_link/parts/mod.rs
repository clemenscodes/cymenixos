#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ProfileLinkParts {
    pub ordinal: u64,
    pub target: String,
}
