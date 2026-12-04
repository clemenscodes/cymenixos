mod entry;
mod partition_table;

use serde::Deserialize;
use transition_core_storage_inventory::inventory::Inventory;

use crate::Error;
use partition_table::PartitionTableDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
pub struct InventoryDocument {
    #[serde(rename = "partitiontable", default)]
    partition_table: Option<PartitionTableDocument>,
}

impl TryFrom<InventoryDocument> for Inventory {
    type Error = Error;

    fn try_from(document: InventoryDocument) -> Result<Self, Self::Error> {
        let InventoryDocument { partition_table } = document;
        match partition_table {
            Some(table_document) => Self::try_from(table_document),
            None => Ok(Self::Absence),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_document_without_a_partition_table_is_an_absence()
    -> Result<(), Box<dyn core::error::Error>> {
        let text = "{}";
        let document: InventoryDocument = serde_json::from_str(text)?;

        let inventory = Inventory::try_from(document)?;

        assert_eq!(inventory, Inventory::Absence);
        Ok(())
    }
}
