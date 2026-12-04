pub mod parts;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::role::Role;
use parts::RoleTableParts;
use transition_core_storage_table::table::Table;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RoleTable {
    role: Role,
    table: Table,
}

impl Layer for RoleTable {
    type Layer = DomainLayer;
}

impl ValueObject for RoleTable {}

impl From<RoleTableParts> for RoleTable {
    fn from(parts: RoleTableParts) -> Self {
        let RoleTableParts { role, table } = parts;
        Self { role, table }
    }
}

impl RoleTable {
    #[must_use]
    pub fn role(&self) -> &Role {
        &self.role
    }

    #[must_use]
    pub fn table(&self) -> &Table {
        &self.table
    }
}
