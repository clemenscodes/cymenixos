use alloc::borrow::ToOwned;
use alloc::string::String;
use alloc::vec::Vec;

use crate::package::Package;

const SEPARATOR: u8 = 0;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackageRecord {
    licenses: Vec<String>,
    name: String,
    version: String,
    tree_hash: [u8; 32],
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackageRecordParts<'package> {
    pub package: &'package Package,
    pub tree_hash: [u8; 32],
}

impl From<PackageRecordParts<'_>> for PackageRecord {
    fn from(parts: PackageRecordParts<'_>) -> Self {
        let PackageRecordParts { package, tree_hash } = parts;
        Self {
            licenses: package.licenses().to_vec(),
            name: package.name().to_owned(),
            version: package.version().to_owned(),
            tree_hash,
        }
    }
}

impl PackageRecord {
    #[must_use]
    pub fn encoded_bytes(&self) -> Vec<u8> {
        let mut encoded_bytes = b"package".to_vec();
        encoded_bytes.push(SEPARATOR);
        for license in &self.licenses {
            encoded_bytes.extend_from_slice(license.as_bytes());
            encoded_bytes.push(SEPARATOR);
        }
        encoded_bytes.push(SEPARATOR);
        encoded_bytes.extend_from_slice(self.name.as_bytes());
        encoded_bytes.push(SEPARATOR);
        encoded_bytes.extend_from_slice(self.version.as_bytes());
        encoded_bytes.push(SEPARATOR);
        encoded_bytes.extend_from_slice(&self.tree_hash);
        encoded_bytes
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::package::PackageParts;

    fn package_factory(licenses: &[&str]) -> Package {
        Package::from(PackageParts {
            source: "/store/a-tool-1.0".to_owned(),
            name: "tool-1.0".to_owned(),
            version: "1.0".to_owned(),
            licenses: licenses.iter().copied().map(str::to_owned).collect(),
            references: Vec::new(),
        })
    }

    #[test]
    fn the_license_of_a_package_changes_its_record() {
        let free_package = package_factory(&["MIT"]);
        let unfree_package = package_factory(&["LicenseRef-unfree"]);
        let free_record = PackageRecord::from(PackageRecordParts {
            package: &free_package,
            tree_hash: [0; 32],
        });
        let unfree_record = PackageRecord::from(PackageRecordParts {
            package: &unfree_package,
            tree_hash: [0; 32],
        });

        let encoded_bytes = free_record.encoded_bytes();

        assert_ne!(encoded_bytes, unfree_record.encoded_bytes());
    }
}
