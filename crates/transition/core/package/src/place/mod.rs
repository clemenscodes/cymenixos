use crate::Error;
use crate::digest::PackageDigest;

const PACKAGE_DIRECTORY: &str = "/usr/lib";
const SEPARATOR: char = '/';

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackagePlace {
    digest: PackageDigest,
    name: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackagePlaceParts {
    pub digest: PackageDigest,
    pub name: String,
}

impl From<PackagePlaceParts> for PackagePlace {
    fn from(parts: PackagePlaceParts) -> Self {
        let PackagePlaceParts { digest, name } = parts;
        Self { digest, name }
    }
}

impl PackagePlace {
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
        let padding_length = length
            .checked_sub(path.len())
            .ok_or_else(|| Error::PlaceExcess {
                place: path.clone(),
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

    fn place_factory() -> PackagePlace {
        PackagePlace::from(PackagePlaceParts {
            digest: PackageDigest::from(&[0_u8; 32]),
            name: "coreutils-9.12".to_owned(),
        })
    }

    #[test]
    fn a_package_lives_below_usr_lib_under_its_digest_and_its_name() {
        let place = place_factory();

        let path = place.path();

        assert_eq!(
            path,
            "/usr/lib/00000000000000000000000000000000-coreutils-9.12"
        );
    }

    #[test]
    fn a_padded_path_reaches_the_length_of_the_store_path_with_slashes() -> Result<(), Error> {
        let place = place_factory();
        let store_path = "/nix/store/00000000000000000000000000000000-coreutils-9.12";

        let padded_path = place.try_padded_path(store_path.len())?;

        assert_eq!(
            padded_path,
            "/usr/lib///00000000000000000000000000000000-coreutils-9.12"
        );
        Ok(())
    }

    #[test]
    fn a_place_longer_than_its_store_path_is_an_error() {
        let place = place_factory();

        let padded_path = place.try_padded_path(10);

        assert!(matches!(padded_path, Err(Error::PlaceExcess { .. })));
    }
}
