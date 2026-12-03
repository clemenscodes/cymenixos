use serde::Deserialize;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct GroupDocument {
    name: String,
}

impl From<GroupDocument> for String {
    fn from(document: GroupDocument) -> Self {
        document.name
    }
}
