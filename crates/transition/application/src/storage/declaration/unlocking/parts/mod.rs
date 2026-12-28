use crate::storage::declaration::enrollment::Enrollment;
use crate::storage::declaration::key_source::KeySource;
use crate::storage::declaration::overhead::Overhead;
use crate::storage::declaration::tools::Tools;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct UnlockingParts {
    pub tools: Tools,
    pub key_source: Option<KeySource>,
    pub overhead: Overhead,
    pub enrollment: Option<Enrollment>,
    pub remote_unlock: bool,
}
