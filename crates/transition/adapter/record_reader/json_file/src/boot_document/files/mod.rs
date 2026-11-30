use serde::Deserialize;
use transition_application::boot_record::files::Files;
use transition_application::boot_record::files::parts::FilesParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct FilesDocument {
    directory: String,
    mount_point: String,
}

impl From<FilesDocument> for Files {
    fn from(document: FilesDocument) -> Self {
        let FilesDocument {
            directory,
            mount_point,
        } = document;
        let parts = FilesParts {
            directory,
            mount_point,
        };
        Self::from(parts)
    }
}
