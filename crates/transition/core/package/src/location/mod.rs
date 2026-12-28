use alloc::format;
use alloc::string::String;
use alloc::string::ToString;

use crate::Error;
use crate::digest::PackageDigest;

const PACKAGE_DIRECTORY: &str = "/usr/lib";
const SEPARATOR: char = '/';

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackageLocation {
    digest: PackageDigest,
    name: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackageLocationParts {
    pub digest: PackageDigest,
    pub name: String,
}

impl From<PackageLocationParts> for PackageLocation {
    fn from(parts: PackageLocationParts) -> Self {
        let PackageLocationParts { digest, name } = parts;
        Self { digest, name }
    }
}

impl PackageLocation {
    #[must_use]
    pub fn digest(&self) -> &PackageDigest {
        &self.digest
    }

    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    #[must_use]
    pub fn directory_name(&self) -> String {
        format!("{}-{}", self.digest.text(), self.name)
    }

    #[must_use]
    pub fn path(&self) -> String {
        format!("{PACKAGE_DIRECTORY}{SEPARATOR}{}", self.directory_name())
    }

    pub fn try_padded_path(&self, length: usize) -> Result<String, Error> {
        let path = self.path();
        let padding_length =
            length
                .checked_sub(path.len())
                .ok_or_else(|| Error::LocationExcess {
                    location: path.clone(),
                    length,
                })?;
        let padding = SEPARATOR.to_string().repeat(padding_length);
        Ok(format!(
            "{PACKAGE_DIRECTORY}{padding}{SEPARATOR}{}",
            self.directory_name()
        ))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::borrow::ToOwned;

    fn location_factory() -> PackageLocation {
        PackageLocation::from(PackageLocationParts {
            digest: PackageDigest::from(&[0_u8; 32]),
            name: "coreutils-9.12".to_owned(),
        })
    }

    #[test]
    fn a_package_lives_below_usr_lib_under_its_digest_and_its_name() {
        let location = location_factory();

        let path = location.path();

        assert_eq!(
            path,
            "/usr/lib/00000000000000000000000000000000-coreutils-9.12"
        );
    }

    #[test]
    fn a_padded_path_reaches_the_length_of_the_store_path_with_slashes() -> Result<(), Error> {
        let location = location_factory();
        let store_path = "/nix/store/00000000000000000000000000000000-coreutils-9.12";

        let padded_path = location.try_padded_path(store_path.len())?;

        assert_eq!(
            padded_path,
            "/usr/lib///00000000000000000000000000000000-coreutils-9.12"
        );
        Ok(())
    }

    #[test]
    fn a_location_longer_than_its_store_path_is_an_error() {
        let location = location_factory();

        let padded_path = location.try_padded_path(10);

        assert!(matches!(padded_path, Err(Error::LocationExcess { .. })));
    }
}
