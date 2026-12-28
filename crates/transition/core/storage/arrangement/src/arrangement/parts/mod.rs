use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;
use transition_core_storage_disk::extent::Extent;
use transition_core_storage_partition::identifier::Identifier;
use transition_core_storage_partition::name::Name;
use transition_core_storage_partition::preservation::Preservation;
use transition_core_storage_partition::type_code::TypeCode;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ArrangementParts {
    pub name: Name,
    pub identifier: Identifier,
    pub type_code: TypeCode,
    pub extent: Extent,
    pub position: usize,
    pub table_name: Option<Name>,
    pub preservation: Preservation,
}

impl Layer for ArrangementParts {
    type Layer = DomainLayer;
}

impl ValueObject for ArrangementParts {}
