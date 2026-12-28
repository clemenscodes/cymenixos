mod enrollment;

use serde::Deserialize;
use transition_application::storage::declaration::enrollment::Enrollment;
use transition_application::storage::declaration::key_source::KeySource;
use transition_application::storage::declaration::overhead::Overhead;
use transition_application::storage::declaration::tools::Tools;
use transition_application::storage::declaration::unlocking::Unlocking;
use transition_application::storage::declaration::unlocking::parts::UnlockingParts;

use crate::declaration_document::tools::ToolsDocument;
use enrollment::EnrollmentDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct UnlockingDocument {
    tools: ToolsDocument,
    key_source: Option<String>,
    overhead: u64,
    enrollment: Option<EnrollmentDocument>,
    #[serde(default)]
    remote_unlock: bool,
}

impl From<UnlockingDocument> for Unlocking {
    fn from(document: UnlockingDocument) -> Self {
        let UnlockingDocument {
            tools,
            key_source,
            overhead,
            enrollment,
            remote_unlock,
        } = document;
        let parts = UnlockingParts {
            tools: Tools::from(tools),
            key_source: key_source.map(KeySource::from),
            overhead: Overhead::from(overhead),
            enrollment: enrollment.map(Enrollment::from),
            remote_unlock,
        };
        Self::from(parts)
    }
}
