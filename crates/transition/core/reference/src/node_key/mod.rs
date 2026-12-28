use alloc::borrow::ToOwned;
use alloc::string::String;
use alloc::vec::Vec;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct NodeKey {
    text: String,
    segments: Vec<String>,
}

impl From<&str> for NodeKey {
    fn from(text: &str) -> Self {
        let segments = text.split('.').map(str::to_owned).collect();
        Self {
            text: text.to_owned(),
            segments,
        }
    }
}

impl NodeKey {
    #[must_use]
    pub fn text(&self) -> &str {
        &self.text
    }

    #[must_use]
    pub fn segments(&self) -> &[String] {
        &self.segments
    }
}
