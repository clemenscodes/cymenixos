use transition_core_entry::content;

use crate::entry::capabilities::Capabilities;
use crate::entry::mode::Mode;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Content {
    Link {
        target: String,
    },
    File {
        source: String,
        mode: Mode,
        capabilities: Option<Capabilities>,
    },
    Directory {
        mode: Mode,
    },
    Mirror {
        source: String,
    },
}

impl From<Content> for content::Content {
    fn from(content: Content) -> Self {
        match content {
            Content::Link { target } => Self::Link { target },
            Content::File {
                source,
                mode,
                capabilities,
            } => Self::File {
                source,
                mode: mode.into(),
                capabilities: capabilities.map(Into::into),
            },
            Content::Directory { mode } => Self::Directory { mode: mode.into() },
            Content::Mirror { source } => Self::Mirror { source },
        }
    }
}

impl From<content::Content> for Content {
    fn from(content: content::Content) -> Self {
        match content {
            content::Content::Link { target } => Self::Link { target },
            content::Content::File {
                source,
                mode,
                capabilities,
            } => Self::File {
                source,
                mode: mode.into(),
                capabilities: capabilities.map(Into::into),
            },
            content::Content::Directory { mode } => Self::Directory { mode: mode.into() },
            content::Content::Mirror { source } => Self::Mirror { source },
        }
    }
}
