use std::collections::BTreeMap;

use transition_core_reference::reference::Reference;

use crate::fixture::error::FixtureError;
use crate::fixture::error::absence_error;
use crate::port::source::reference::ReferenceSource;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ReferenceSourceFixture {
    references: BTreeMap<String, Reference>,
}

impl ReferenceSourceFixture {
    pub fn insert_reference(&mut self, path: &str, reference: Reference) {
        let owned_path = path.to_owned();
        self.references.insert(owned_path, reference);
    }
}

impl ReferenceSource for ReferenceSourceFixture {
    type Error = FixtureError;

    fn try_read_reference(&self, path: &str) -> Result<Reference, Self::Error> {
        self.references
            .get(path)
            .cloned()
            .ok_or_else(|| absence_error(path))
    }
}
