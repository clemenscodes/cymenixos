use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::role::Role;
use transition_core_storage_table::table::Table;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RoleTableParts {
    pub role: Role,
    pub table: Table,
}

impl Layer for RoleTableParts {
    type Layer = DomainLayer;
}

impl ValueObject for RoleTableParts {}
