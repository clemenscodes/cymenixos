pub mod parts;

use crate::storage::declaration::role::Role;
use crate::storage::table::Table;
use parts::RoleTableParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RoleTable {
    role: Role,
    table: Table,
}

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
