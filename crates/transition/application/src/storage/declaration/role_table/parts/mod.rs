use crate::storage::declaration::role::Role;
use crate::storage::table::Table;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RoleTableParts {
    pub role: Role,
    pub table: Table,
}
