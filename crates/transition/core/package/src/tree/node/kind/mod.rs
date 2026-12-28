use alloc::string::String;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum NodeKind {
    Directory,
    PlainFile { digest: [u8; 32] },
    ExecutableFile { digest: [u8; 32] },
    Link { target: String },
}

impl NodeKind {
    #[must_use]
    pub fn label(&self) -> &'static str {
        match self {
            Self::Directory => "directory",
            Self::PlainFile { .. } => "file",
            Self::ExecutableFile { .. } => "executable",
            Self::Link { .. } => "link",
        }
    }

    #[must_use]
    pub fn content(&self) -> &[u8] {
        match self {
            Self::Directory => &[],
            Self::PlainFile { digest } | Self::ExecutableFile { digest } => digest,
            Self::Link { target } => target.as_bytes(),
        }
    }
}
