pub mod parts;

use parts::ProfileLinkParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ProfileLink {
    ordinal: u64,
    target: String,
}

impl From<ProfileLinkParts> for ProfileLink {
    fn from(parts: ProfileLinkParts) -> Self {
        let ProfileLinkParts { ordinal, target } = parts;
        Self { ordinal, target }
    }
}

impl ProfileLink {
    pub fn ordinal(&self) -> u64 {
        self.ordinal
    }

    pub fn target(&self) -> &str {
        &self.target
    }
}
