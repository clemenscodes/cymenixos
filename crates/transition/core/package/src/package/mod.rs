use alloc::string::String;
use alloc::vec::Vec;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Package {
    source: String,
    name: String,
    version: String,
    licenses: Vec<String>,
    references: Vec<String>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackageParts {
    pub source: String,
    pub name: String,
    pub version: String,
    pub licenses: Vec<String>,
    pub references: Vec<String>,
}

impl From<PackageParts> for Package {
    fn from(parts: PackageParts) -> Self {
        let PackageParts {
            source,
            name,
            version,
            mut licenses,
            references,
        } = parts;
        licenses.sort();
        licenses.dedup();
        Self {
            source,
            name,
            version,
            licenses,
            references,
        }
    }
}

impl From<Package> for PackageParts {
    fn from(package: Package) -> Self {
        let Package {
            source,
            name,
            version,
            licenses,
            references,
        } = package;
        Self {
            source,
            name,
            version,
            licenses,
            references,
        }
    }
}

impl Package {
    #[must_use]
    pub fn source(&self) -> &str {
        &self.source
    }

    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    #[must_use]
    pub fn version(&self) -> &str {
        &self.version
    }

    #[must_use]
    pub fn licenses(&self) -> &[String] {
        &self.licenses
    }

    #[must_use]
    pub fn references(&self) -> &[String] {
        &self.references
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::borrow::ToOwned;
    use alloc::vec;

    #[test]
    fn the_licenses_of_a_package_are_sorted_and_each_appears_once() {
        let parts = PackageParts {
            source: "/store/a-tool-1.0".to_owned(),
            name: "tool-1.0".to_owned(),
            version: "1.0".to_owned(),
            licenses: vec!["MIT".to_owned(), "Apache-2.0".to_owned(), "MIT".to_owned()],
            references: Vec::new(),
        };

        let package = Package::from(parts);

        assert_eq!(package.licenses(), ["Apache-2.0", "MIT"]);
    }
}
