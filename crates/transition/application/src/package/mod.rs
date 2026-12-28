pub mod closure;
pub mod digest;
pub mod location;
pub mod locations;
pub mod rewriting;
pub mod source;
pub mod value_error;

use transition_core_package::package;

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
            licenses,
            references,
        } = parts;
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

impl From<Package> for package::Package {
    fn from(package: Package) -> Self {
        let Package {
            source,
            name,
            version,
            licenses,
            references,
        } = package;
        Self::from(package::PackageParts {
            source,
            name,
            version,
            licenses,
            references,
        })
    }
}

impl From<package::Package> for Package {
    fn from(package: package::Package) -> Self {
        let package::PackageParts {
            source,
            name,
            version,
            licenses,
            references,
        } = package.into();
        Self {
            source,
            name,
            version,
            licenses,
            references,
        }
    }
}
