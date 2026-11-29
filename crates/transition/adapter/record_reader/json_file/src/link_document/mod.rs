use serde::Deserialize;
use serde::Serialize;
use transition_core_link::link::Link;
use transition_core_link::link::LinkParts;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize, Serialize)]
#[serde(deny_unknown_fields)]
pub struct LinkDocument {
    path: String,
    target: String,
}

impl From<LinkDocument> for Link {
    fn from(document: LinkDocument) -> Self {
        let LinkDocument { path, target } = document;
        let parts = LinkParts { path, target };
        Self::from(parts)
    }
}

impl From<&Link> for LinkDocument {
    fn from(link: &Link) -> Self {
        let path = link.path().to_owned();
        let target = link.target().to_owned();
        Self { path, target }
    }
}
