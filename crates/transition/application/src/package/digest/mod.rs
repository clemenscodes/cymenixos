use transition_core_package::digest;

use crate::package::value_error::ValueError;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackageDigest {
    digest: digest::PackageDigest,
}

impl From<&[u8; 32]> for PackageDigest {
    fn from(value: &[u8; 32]) -> Self {
        let digest = digest::PackageDigest::from(value);
        Self { digest }
    }
}

impl TryFrom<&str> for PackageDigest {
    type Error = ValueError;

    fn try_from(text: &str) -> Result<Self, Self::Error> {
        let digest = digest::PackageDigest::try_from(text)?;
        Ok(Self { digest })
    }
}

impl PackageDigest {
    #[must_use]
    pub fn text(&self) -> &str {
        self.digest.text()
    }
}

impl From<PackageDigest> for digest::PackageDigest {
    fn from(value: PackageDigest) -> Self {
        value.digest
    }
}

impl From<digest::PackageDigest> for PackageDigest {
    fn from(digest: digest::PackageDigest) -> Self {
        Self { digest }
    }
}
