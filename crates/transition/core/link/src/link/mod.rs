#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Link {
    path: String,
    target: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct LinkParts {
    pub path: String,
    pub target: String,
}

impl From<LinkParts> for Link {
    fn from(parts: LinkParts) -> Self {
        let LinkParts { path, target } = parts;
        Self { path, target }
    }
}

impl Link {
    #[must_use]
    pub fn path(&self) -> &str {
        &self.path
    }

    #[must_use]
    pub fn target(&self) -> &str {
        &self.target
    }
}
