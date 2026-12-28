use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;
use transition_core_storage_layer::migration_admission::MigrationAdmission;

use crate::storage::declaration::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub(crate) enum LayerKind {
    Plain,
    Encryption { shrinkage: Option<Tool> },
    Volume,
}

impl Layer for LayerKind {
    type Layer = ApplicationLayer;
}

impl LayerKind {
    pub(crate) fn migration_admission(&self) -> MigrationAdmission {
        match self {
            Self::Encryption { shrinkage: None } => MigrationAdmission::Refusal,
            Self::Encryption { shrinkage: Some(_) } | Self::Plain | Self::Volume => {
                MigrationAdmission::Acceptance
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_encryption_migrates_in_situ_only_where_its_content_shrinks() {
        let kinds = [
            LayerKind::Encryption { shrinkage: None },
            LayerKind::Encryption {
                shrinkage: Some(Tool::from("ext4-shrinkage")),
            },
            LayerKind::Plain,
            LayerKind::Volume,
        ];

        let admissions = kinds.map(|kind| kind.migration_admission());

        assert_eq!(
            admissions,
            [
                MigrationAdmission::Refusal,
                MigrationAdmission::Acceptance,
                MigrationAdmission::Acceptance,
                MigrationAdmission::Acceptance,
            ]
        );
    }
}
