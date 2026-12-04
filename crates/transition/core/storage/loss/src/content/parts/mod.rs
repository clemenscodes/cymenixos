use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;
use transition_core_storage_declaration::device_path::DevicePath;

use crate::byte_size::ByteSize;
use crate::format::Format;
use crate::label::Label;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ContentParts {
    pub device: DevicePath,
    pub format: Option<Format>,
    pub label: Option<Label>,
    pub size: ByteSize,
}

impl Layer for ContentParts {
    type Layer = DomainLayer;
}

impl ValueObject for ContentParts {}
