use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;
use transition_core_storage_size::quantity::Quantity;

use crate::sector_size::SectorSize;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct DiskParts {
    pub capacity: Quantity,
    pub sector_size: SectorSize,
}

impl Layer for DiskParts {
    type Layer = DomainLayer;
}

impl ValueObject for DiskParts {}
