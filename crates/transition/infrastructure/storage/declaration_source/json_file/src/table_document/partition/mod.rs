mod preservation;

use serde::Deserialize;
use transition_application::storage::partition::Partition;
use transition_application::storage::partition::identifier::Identifier;
use transition_application::storage::partition::name::Name;
use transition_application::storage::partition::parts::PartitionParts;
use transition_application::storage::partition::preservation::Preservation;
use transition_application::storage::partition::type_code::TypeCode;
use transition_application::storage::size::Size;

use crate::Error;
use preservation::PreservationDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PartitionDocument {
    name: String,
    identifier: String,
    #[serde(rename = "type")]
    type_code: String,
    size: String,
    preservation: PreservationDocument,
}

impl TryFrom<PartitionDocument> for Partition {
    type Error = Error;

    fn try_from(document: PartitionDocument) -> Result<Self, Self::Error> {
        let PartitionDocument {
            name,
            identifier,
            type_code,
            size,
            preservation,
        } = document;
        let partition_preservation = match preservation {
            PreservationDocument::Foreign => Preservation::Foreign,
            PreservationDocument::Creation => {
                let size_text = size.as_str();
                let partition_size = Size::try_from(size_text).map_err(|error| Error::Size {
                    partition_name: name.clone(),
                    description: error.to_string(),
                })?;
                Preservation::Creation {
                    size: partition_size,
                }
            }
        };
        let parts = PartitionParts {
            name: Name::from(name),
            identifier: Identifier::from(identifier),
            type_code: TypeCode::from(type_code.as_str()),
            preservation: partition_preservation,
        };
        Ok(Self::from(parts))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_size_of_a_foreign_partition_is_ignored() -> Result<(), Box<dyn core::error::Error>> {
        let text = r#"{"name": "windows", "identifier": "B", "type": "0FC63DAF-8483-4772-8E79-3D69D8477DE4", "size": "anything", "preservation": "foreign"}"#;
        let document: PartitionDocument = serde_json::from_str(text)?;

        let partition = Partition::try_from(document)?;

        assert_eq!(partition.preservation(), Preservation::Foreign);
        Ok(())
    }
}
