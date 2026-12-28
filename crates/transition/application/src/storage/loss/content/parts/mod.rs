use crate::storage::declaration::device_path::DevicePath;
use crate::storage::loss::byte_size::ByteSize;
use crate::storage::loss::format::Format;
use crate::storage::loss::label::Label;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ContentParts {
    pub device: DevicePath,
    pub format: Option<Format>,
    pub label: Option<Label>,
    pub size: ByteSize,
}
