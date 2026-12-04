use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;
use transition_core_storage_partition::identifier::Identifier;
use transition_core_storage_partition::partition::Partition;

use crate::reference::Reference;
use crate::scheme::Scheme;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct TableParts {
    pub scheme: Scheme,
    pub identifier: Identifier,
    pub reference: Reference,
    pub partitions: Vec<Partition>,
}

impl Layer for TableParts {
    type Layer = DomainLayer;
}

impl ValueObject for TableParts {}
