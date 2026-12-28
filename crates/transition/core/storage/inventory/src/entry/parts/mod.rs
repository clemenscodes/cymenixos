use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;
use transition_core_storage_disk::extent::Extent;
use transition_core_storage_partition::identifier::Identifier;
use transition_core_storage_partition::name::Name;
use transition_core_storage_partition::type_code::TypeCode;

use crate::node::Node;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EntryParts {
    pub node: Node,
    pub position: usize,
    pub extent: Extent,
    pub type_code: TypeCode,
    pub identifier: Identifier,
    pub name: Option<Name>,
}

impl Layer for EntryParts {
    type Layer = DomainLayer;
}

impl ValueObject for EntryParts {}
