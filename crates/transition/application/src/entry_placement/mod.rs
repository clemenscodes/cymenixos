use std::collections::BTreeMap;

use transition_core_entry::content::Content;
use transition_core_entry::entry::Entry;
use transition_core_entry::operation::Operation;
use transition_core_entry::synchronization::Synchronization;
use transition_core_entry::synchronization::parts::SynchronizationParts;

use crate::Error;
use crate::error::file_system_error;
use crate::port::file_system::FileSystem;

pub(crate) struct EntryPlacement<'ports, F: FileSystem> {
    file_system: &'ports F,
}

impl<'ports, F: FileSystem> From<&'ports F> for EntryPlacement<'ports, F> {
    fn from(file_system: &'ports F) -> Self {
        Self { file_system }
    }
}

impl<F: FileSystem> EntryPlacement<'_, F> {
    pub(crate) fn try_place_entries(
        &self,
        desired_entries: Vec<Entry>,
        previous_entries: Vec<Entry>,
    ) -> Result<(), Error> {
        let mut presences = BTreeMap::new();
        for entry in &desired_entries {
            if let Content::Link { .. } = entry.content() {
                let entry_path = entry.path();
                let presence = self
                    .file_system
                    .try_read_presence(entry_path)
                    .map_err(|error| file_system_error(entry_path, &error))?;
                presences.insert(entry_path.to_owned(), presence);
            }
        }
        let parts = SynchronizationParts {
            desired_entries,
            previous_entries,
            presences,
        };
        let synchronization = Synchronization::from(parts);
        for operation in synchronization.operations() {
            self.try_conduct_operation(operation)?;
        }
        Ok(())
    }

    fn try_conduct_operation(&self, operation: &Operation) -> Result<(), Error> {
        match operation {
            Operation::Placement { entry } => self
                .file_system
                .try_place_entry(entry)
                .map_err(|error| file_system_error(entry.path(), &error)),
            Operation::Removal { path } => self
                .file_system
                .try_remove_entry(path)
                .map_err(|error| file_system_error(path, &error)),
        }
    }
}
