use std::collections::BTreeMap;

use transition_core_entry::synchronization::Synchronization;
use transition_core_entry::synchronization::parts::SynchronizationParts;

use crate::Error;
use crate::entry::Entry;
use crate::entry::content::Content;
use crate::entry::operation::Operation;
use crate::entry::parts::EntryParts;
use crate::error::file_system_error;
use crate::port::file_system::FileSystem;

fn base_name(path: &str) -> &str {
    path.rsplit('/').next().unwrap_or(path)
}

fn file_location(entries: &[Entry], indices: &[usize], canonical: &str) -> Option<usize> {
    let canonical_name = base_name(canonical);
    indices
        .iter()
        .copied()
        .find(|index| base_name(entries[*index].path()) == canonical_name)
        .or_else(|| indices.first().copied())
}

pub(crate) struct EntryCreation<'ports, F: FileSystem> {
    file_system: &'ports F,
}

impl<'ports, F: FileSystem> From<&'ports F> for EntryCreation<'ports, F> {
    fn from(file_system: &'ports F) -> Self {
        Self { file_system }
    }
}

impl<F: FileSystem> EntryCreation<'_, F> {
    pub(crate) fn try_write_entries(
        &self,
        desired_entries: Vec<Entry>,
        previous_entries: Vec<Entry>,
        homes: &[String],
    ) -> Result<BTreeMap<String, Vec<Operation>>, Error> {
        let desired_entries = self.try_link_within_hierarchy(desired_entries)?;
        let mut presences = BTreeMap::new();
        for entry in &desired_entries {
            if let Content::Link { .. } = entry.content() {
                let entry_path = entry.path();
                let presence = self
                    .file_system
                    .try_read_presence(entry_path)
                    .map_err(|error| file_system_error(entry_path, &error))?;
                presences.insert(entry_path.to_owned(), presence.into());
            }
        }
        let parts = SynchronizationParts {
            desired_entries: desired_entries.into_iter().map(Into::into).collect(),
            previous_entries: previous_entries.into_iter().map(Into::into).collect(),
            presences,
        };
        let synchronization = Synchronization::from(parts);
        let mut home_operations: BTreeMap<String, Vec<Operation>> = BTreeMap::new();
        for core_operation in synchronization.operations() {
            let operation = Operation::from(core_operation.clone());
            let path = match &operation {
                Operation::Creation { entry } => entry.path(),
                Operation::Removal { path } => path.as_str(),
            };
            let maybe_home = homes.iter().find(|home| {
                path.strip_prefix(home.as_str())
                    .is_some_and(|remainder| remainder.starts_with('/'))
            });
            match maybe_home {
                Some(home) => home_operations
                    .entry(home.clone())
                    .or_default()
                    .push(operation),
                None => self.try_conduct_operation(&operation)?,
            }
        }
        Ok(home_operations)
    }

    fn try_link_within_hierarchy(&self, desired_entries: Vec<Entry>) -> Result<Vec<Entry>, Error> {
        let mut groups: BTreeMap<String, Vec<usize>> = BTreeMap::new();
        for (index, entry) in desired_entries.iter().enumerate() {
            let Content::Link { target } = entry.content() else {
                continue;
            };
            let maybe_canonical = self
                .file_system
                .try_read_canonical_path(target)
                .map_err(|error| file_system_error(entry.path(), &error))?;
            if let Some(canonical) = maybe_canonical {
                groups.entry(canonical).or_default().push(index);
            }
        }
        let mut entries = desired_entries;
        for (canonical, indices) in groups {
            if indices.len() < 2 {
                continue;
            }
            let Some(representative) = file_location(&entries, &indices, &canonical) else {
                continue;
            };
            let representative_path = entries[representative].path().to_owned();
            for index in indices {
                if index == representative {
                    continue;
                }
                let parts = EntryParts {
                    path: entries[index].path().to_owned(),
                    content: Content::Link {
                        target: representative_path.clone(),
                    },
                };
                entries[index] = Entry::from(parts);
            }
        }
        Ok(entries)
    }

    fn try_conduct_operation(&self, operation: &Operation) -> Result<(), Error> {
        match operation {
            Operation::Creation { entry } => self
                .file_system
                .try_write_entry(entry)
                .map_err(|error| file_system_error(entry.path(), &error)),
            Operation::Removal { path } => self
                .file_system
                .try_remove_entry(path)
                .map_err(|error| file_system_error(path, &error)),
        }
    }
}
