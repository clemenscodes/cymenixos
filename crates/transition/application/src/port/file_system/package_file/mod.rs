#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackageFile {
    path: String,
    data: Vec<u8>,
    source: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackageFileParts {
    pub path: String,
    pub data: Vec<u8>,
    pub source: String,
}

impl From<PackageFileParts> for PackageFile {
    fn from(parts: PackageFileParts) -> Self {
        let PackageFileParts { path, data, source } = parts;
        Self { path, data, source }
    }
}

impl PackageFile {
    #[must_use]
    pub fn path(&self) -> &str {
        &self.path
    }

    #[must_use]
    pub fn data(&self) -> &[u8] {
        &self.data
    }

    #[must_use]
    pub fn source(&self) -> &str {
        &self.source
    }
}
