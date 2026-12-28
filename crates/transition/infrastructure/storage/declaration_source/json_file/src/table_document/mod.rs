mod partition;
mod reference;
mod scheme;

use serde::Deserialize;
use transition_application::storage::partition::Partition;
use transition_application::storage::partition::identifier::Identifier;
use transition_application::storage::table::Table;
use transition_application::storage::table::parts::TableParts;
use transition_application::storage::table::reference::Reference;
use transition_application::storage::table::scheme::Scheme;

use crate::Error;
use partition::PartitionDocument;
use reference::ReferenceDocument;
use scheme::SchemeDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct TableDocument {
    #[serde(rename = "table")]
    scheme: SchemeDocument,
    identifier: String,
    #[serde(default)]
    reference: ReferenceDocument,
    partitions: Vec<PartitionDocument>,
}

impl TryFrom<TableDocument> for Table {
    type Error = Error;

    fn try_from(document: TableDocument) -> Result<Self, Self::Error> {
        let TableDocument {
            scheme,
            identifier,
            reference,
            partitions: partition_documents,
        } = document;
        let partitions = partition_documents
            .into_iter()
            .map(Partition::try_from)
            .collect::<Result<Vec<Partition>, Error>>()?;
        let parts = TableParts {
            scheme: Scheme::from(scheme),
            identifier: Identifier::from(identifier),
            reference: Reference::from(reference),
            partitions,
        };
        Ok(Self::from(parts))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_application::storage::partition::preservation::Preservation;
    use transition_application::storage::partition::type_code::TypeCode;
    use transition_application::storage::size::Size;
    use transition_application::storage::size::share::Share;
    use transition_application::storage::table::designation::Designation;
    use transition_application::storage::table::scheme::carrier::Carrier;

    #[test]
    fn a_description_decodes_into_its_table() -> Result<(), Box<dyn core::error::Error>> {
        let text = r#"{"table": "gpt", "identifier": "8F3C0D2E-0000-4000-8000-000000000000", "partitions": [{"name": "bios_boot", "identifier": "A", "type": "21686148-6449-6E6F-744E-656564454649", "size": "1M", "preservation": "creation"}, {"name": "windows", "identifier": "B", "type": "0FC63DAF-8483-4772-8E79-3D69D8477DE4", "size": "100%", "preservation": "foreign"}, {"name": "home", "identifier": "C", "type": "0FC63DAF-8483-4772-8E79-3D69D8477DE4", "size": "100%", "preservation": "creation"}]}"#;
        let document: TableDocument = serde_json::from_str(text)?;
        let amount = Size::try_from("1M")?;
        let share = Share::WHOLE;

        let table = Table::try_from(document)?;

        let designation = table.scheme().designation();
        let preservations: Vec<Preservation> = table
            .partitions()
            .iter()
            .map(Partition::preservation)
            .collect();
        let type_codes: Vec<&TypeCode> = table
            .partitions()
            .iter()
            .map(Partition::type_code)
            .collect();
        let bios_boot = TypeCode::from("21686148-6449-6e6f-744e-656564454649");
        let data = TypeCode::from("0fc63daf-8483-4772-8e79-3d69d8477de4");
        let expectation = vec![
            Preservation::Creation { size: amount },
            Preservation::Foreign,
            Preservation::Creation {
                size: Size::Share { share },
            },
        ];
        assert_eq!(designation, &Designation::from("gpt"));
        assert_eq!(table.reference(), Reference::Identifier);
        assert_eq!(preservations, expectation);
        assert_eq!(type_codes, vec![&bios_boot, &data, &data]);
        Ok(())
    }

    #[test]
    fn a_reference_by_label_decodes_into_its_reference() -> Result<(), Box<dyn core::error::Error>>
    {
        let text = r#"{"table": "gpt", "identifier": "A", "reference": "label", "partitions": []}"#;
        let document: TableDocument = serde_json::from_str(text)?;

        let table = Table::try_from(document)?;

        assert_eq!(table.reference(), Reference::Label);
        Ok(())
    }

    #[test]
    fn a_description_of_an_entire_disk_decodes_into_the_disk_as_its_carrier()
    -> Result<(), Box<dyn core::error::Error>> {
        let text = r#"{"table": "entire_disk", "identifier": "S6B0NL0W000001", "partitions": []}"#;
        let document: TableDocument = serde_json::from_str(text)?;

        let table = Table::try_from(document)?;

        let carrier = table.scheme().carrier();
        assert_eq!(carrier, Carrier::Disk);
        assert_eq!(table.partitions(), []);
        Ok(())
    }

    #[test]
    fn an_unknown_reference_is_an_error() {
        let text = r#"{"table": "gpt", "identifier": "A", "reference": "uuid", "partitions": []}"#;

        let document: Result<TableDocument, serde_json::Error> = serde_json::from_str(text);

        assert!(document.is_err());
    }

    #[test]
    fn an_unknown_field_is_an_error() {
        let text = r#"{"table": "gpt", "identifier": "A", "partitions": [], "disk": "vda"}"#;

        let document: Result<TableDocument, serde_json::Error> = serde_json::from_str(text);

        assert!(document.is_err());
    }

    #[test]
    fn a_size_that_is_neither_an_amount_nor_a_share_names_the_partition_and_the_text()
    -> Result<(), serde_json::Error> {
        let text = r#"{"table": "mbr", "identifier": "0x8f3c0d2e", "partitions": [{"name": "root", "identifier": "8f3c0d2e-01", "type": "0FC63DAF-8483-4772-8E79-3D69D8477DE4", "size": "12X", "preservation": "creation"}]}"#;
        let document: TableDocument = serde_json::from_str(text)?;

        let table = Table::try_from(document);

        let description = table.map_err(|error| error.to_string());
        let expectation = "partition root: size 12X is neither an amount nor a share";
        assert_eq!(description, Err(expectation.to_owned()));
        Ok(())
    }
}
