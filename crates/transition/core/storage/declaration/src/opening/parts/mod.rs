use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::device_path::DevicePath;
use crate::mapper_name::MapperName;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct OpeningParts {
    pub mapper_name: MapperName,
    pub device: DevicePath,
}

impl Layer for OpeningParts {
    type Layer = DomainLayer;
}

impl ValueObject for OpeningParts {}
