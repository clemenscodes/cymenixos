use crate::storage::declaration::device_path::DevicePath;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum SearchOutcome {
    Device(DevicePath),
    Absence { description: String },
}
