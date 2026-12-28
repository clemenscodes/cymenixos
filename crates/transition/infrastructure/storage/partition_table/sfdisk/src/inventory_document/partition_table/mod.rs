use serde::Deserialize;
use transition_application::storage::inventory::Inventory;
use transition_application::storage::inventory::entry::Entry;
use transition_application::storage::partition::identifier::Identifier;
use transition_application::storage::table::designation::Designation;

use crate::Error;
use crate::inventory_document::entry::EntryDocument;

const DOS_LABEL: &str = "dos";
const MBR_DESIGNATION: &str = "mbr";
const SIGNATURE_PREFIX: &str = "0x";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
pub struct PartitionTableDocument {
    label: String,
    id: String,
    #[serde(default)]
    partitions: Vec<EntryDocument>,
}

impl TryFrom<PartitionTableDocument> for Inventory {
    type Error = Error;

    fn try_from(document: PartitionTableDocument) -> Result<Self, Self::Error> {
        let PartitionTableDocument {
            label,
            id: table_identifier,
            partitions: entry_documents,
        } = document;
        let mut entries = Vec::new();
        for entry_document in entry_documents {
            let position = entry_document.try_resolve_position()?;
            let identifier = if label == DOS_LABEL {
                let signature = table_identifier
                    .strip_prefix(SIGNATURE_PREFIX)
                    .unwrap_or(&table_identifier);
                let identifier_text = format!("{signature}-{position:02x}");
                Identifier::from(identifier_text)
            } else {
                entry_document.try_resolve_identifier()?
            };
            let entry_parts = entry_document.entry_parts(position, identifier);
            entries.push(Entry::from(entry_parts));
        }
        let designation_text = if label == DOS_LABEL {
            MBR_DESIGNATION
        } else {
            label.as_str()
        };
        let designation = Designation::from(designation_text);
        Ok(Self::Table {
            designation,
            entries,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_dos_table_is_an_mbr_whose_partitions_are_identified_by_signature_and_position()
    -> Result<(), Box<dyn core::error::Error>> {
        let text = r#"{"label": "dos", "id": "0x8F3C0D2E", "device": "/dev/vda", "unit": "sectors", "sectorsize": 512, "partitions": [{"node": "/dev/vda1", "start": 2048, "size": 204800, "type": "ef"}, {"node": "/dev/vda4", "start": 616448, "size": 1480704, "type": "5"}, {"node": "/dev/vda5", "start": 618496, "size": 204800, "type": "83"}]}"#;
        let document: PartitionTableDocument = serde_json::from_str(text)?;

        let inventory = Inventory::try_from(document)?;

        let identifiers: Vec<String> = inventory
            .entries()
            .iter()
            .map(|entry| entry.identifier().to_string())
            .collect();
        let positions: Vec<usize> = inventory.entries().iter().map(Entry::position).collect();
        assert_eq!(
            inventory.maybe_designation(),
            Some(&Designation::from("mbr"))
        );
        assert_eq!(
            identifiers,
            vec!["8f3c0d2e-01", "8f3c0d2e-04", "8f3c0d2e-05"]
        );
        assert_eq!(positions, vec![1, 4, 5]);
        Ok(())
    }

    #[test]
    fn a_gpt_table_retains_the_uuid_and_the_name_of_every_partition()
    -> Result<(), Box<dyn core::error::Error>> {
        let text = r#"{"label": "gpt", "id": "8F3C0D2E-0000-4000-8000-000000000000", "device": "/dev/nvme0n1", "unit": "sectors", "firstlba": 2048, "lastlba": 8388574, "sectorsize": 512, "partitions": [{"node": "/dev/nvme0n1p12", "start": 2048, "size": 2048, "type": "21686148-6449-6E6F-744E-656564454649", "uuid": "AAAA-BBBB", "name": "bios_boot"}]}"#;
        let document: PartitionTableDocument = serde_json::from_str(text)?;

        let inventory = Inventory::try_from(document)?;

        let entry = inventory.entries().first();
        let identifier = entry.map(|first_entry| first_entry.identifier().to_string());
        let name = entry
            .and_then(|first_entry| first_entry.maybe_name())
            .map(ToString::to_string);
        let type_code = entry.map(|first_entry| first_entry.type_code().to_string());
        assert_eq!(identifier, Some("aaaa-bbbb".to_owned()));
        assert_eq!(name, Some("bios_boot".to_owned()));
        assert_eq!(
            type_code,
            Some("21686148-6449-6e6f-744e-656564454649".to_owned())
        );
        assert_eq!(entry.map(Entry::position), Some(12));
        Ok(())
    }

    #[test]
    fn a_gpt_partition_without_a_uuid_is_an_error() -> Result<(), serde_json::Error> {
        let text = r#"{"label": "gpt", "id": "A", "partitions": [{"node": "/dev/vda1", "start": 2048, "size": 2048, "type": "x"}]}"#;
        let document: PartitionTableDocument = serde_json::from_str(text)?;

        let inventory = Inventory::try_from(document);

        let node = "/dev/vda1".to_owned();
        assert_eq!(inventory, Err(Error::Identifier { node }));
        Ok(())
    }
}
