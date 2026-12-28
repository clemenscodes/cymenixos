pub mod parts;

use crate::storage::declaration::enrollment::Enrollment;
use crate::storage::declaration::key_source::KeySource;
use crate::storage::declaration::overhead::Overhead;
use crate::storage::declaration::tools::Tools;
use parts::UnlockingParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Unlocking {
    tools: Tools,
    key_source: Option<KeySource>,
    overhead: Overhead,
    enrollment: Option<Enrollment>,
    remote_unlock: bool,
}

impl From<UnlockingParts> for Unlocking {
    fn from(parts: UnlockingParts) -> Self {
        let UnlockingParts {
            tools,
            key_source,
            overhead,
            enrollment,
            remote_unlock,
        } = parts;
        Self {
            tools,
            key_source,
            overhead,
            enrollment,
            remote_unlock,
        }
    }
}

impl Unlocking {
    #[must_use]
    pub fn tools(&self) -> &Tools {
        &self.tools
    }

    #[must_use]
    pub fn maybe_key_source(&self) -> Option<&KeySource> {
        self.key_source.as_ref()
    }

    #[must_use]
    pub fn overhead(&self) -> Overhead {
        self.overhead
    }

    #[must_use]
    pub const fn remote_unlock(&self) -> bool {
        self.remote_unlock
    }

    #[must_use]
    pub fn maybe_enrollment(&self) -> Option<&Enrollment> {
        self.enrollment.as_ref()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_unlocking_names_the_source_of_its_key_and_the_overhead_of_its_header() {
        let tools_parts = crate::storage::declaration::tools::parts::ToolsParts {
            probe: None,
            creation: None,
            growth: None,
            migration: None,
            shrinkage: None,
            mount: None,
            opening: None,
            closing: None,
        };
        let parts = UnlockingParts {
            tools: Tools::from(tools_parts),
            key_source: Some(KeySource::from("/var/lib/unlocking/key")),
            overhead: Overhead::from(33_554_432),
            enrollment: None,
            remote_unlock: false,
        };

        let unlocking = Unlocking::from(parts);

        assert_eq!(
            unlocking.maybe_key_source(),
            Some(&KeySource::from("/var/lib/unlocking/key"))
        );
        assert_eq!(unlocking.overhead().byte_count(), 33_554_432);
    }
}
