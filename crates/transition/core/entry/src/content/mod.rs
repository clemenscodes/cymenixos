use alloc::string::String;

use crate::capabilities::Capabilities;
use crate::mode::Mode;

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
