use serde::Deserialize;
use transition_application::storage::declaration::role::Role;
use transition_application::storage::declaration::role_table::RoleTable;
use transition_application::storage::declaration::role_table::parts::RoleTableParts;
use transition_application::storage::table::Table;

use crate::Error;
use crate::table_document::TableDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct RoleTableDocument {
    role: String,
    table: TableDocument,
}

impl TryFrom<RoleTableDocument> for RoleTable {
    type Error = Error;

    fn try_from(document: RoleTableDocument) -> Result<Self, Self::Error> {
        let RoleTableDocument {
            role,
            table: table_document,
        } = document;
        let table = Table::try_from(table_document)?;
        let parts = RoleTableParts {
            role: Role::from(role),
            table,
        };
        Ok(Self::from(parts))
    }
}
