use transition_core_package::rewriting::ReferenceRewriting;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackageFile {
    path: String,
    source: String,
    rewriting: ReferenceRewriting,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackageFileParts {
    pub path: String,
    pub source: String,
    pub rewriting: ReferenceRewriting,
}

impl From<PackageFileParts> for PackageFile {
    fn from(parts: PackageFileParts) -> Self {
        let PackageFileParts {
            path,
            source,
            rewriting,
        } = parts;
        Self {
            path,
            source,
            rewriting,
        }
    }
}

impl PackageFile {
    #[must_use]
    pub fn path(&self) -> &str {
        &self.path
    }

    #[must_use]
    pub fn rewriting(&self) -> &ReferenceRewriting {
        &self.rewriting
    }

    #[must_use]
    pub fn source(&self) -> &str {
        &self.source
    }
}
