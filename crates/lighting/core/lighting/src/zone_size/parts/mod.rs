use alloc::string::String;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ZoneSizeParts {
    pub name: String,
    pub size: u32,
}
