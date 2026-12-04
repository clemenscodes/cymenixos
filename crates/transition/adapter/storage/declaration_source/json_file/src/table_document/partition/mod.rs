mod kind;
mod preservation;

use serde::Deserialize;
use transition_core_storage_partition::identifier::Identifier;
use transition_core_storage_partition::kind::Kind;
use transition_core_storage_partition::name::Name;
use transition_core_storage_partition::partition::Partition;
use transition_core_storage_partition::partition::parts::PartitionParts;
use transition_core_storage_partition::preservation::Preservation;
use transition_core_storage_size::size::Size;

use crate::Error;
use kind::KindDocument;
use preservation::PreservationDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PartitionDocument {
    name: String,
    identifier: String,
    kind: KindDocument,
    size: String,
    preservation: PreservationDocument,
}

impl TryFrom<PartitionDocument> for Partition {
    type Error = Error;

    fn try_from(document: PartitionDocument) -> Result<Self, Self::Error> {
        let PartitionDocument {
            name,
            identifier,
            kind,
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
            kind: Kind::from(kind),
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
        let text = r#"{"name": "windows", "identifier": "B", "kind": "data", "size": "anything", "preservation": "foreign"}"#;
        let document: PartitionDocument = serde_json::from_str(text)?;

        let partition = Partition::try_from(document)?;

        assert_eq!(partition.preservation(), Preservation::Foreign);
        Ok(())
    }
}
