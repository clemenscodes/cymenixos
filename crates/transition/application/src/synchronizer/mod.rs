pub(crate) mod parts;

use std::collections::BTreeMap;

use transition_core_entry::content::Content;
use transition_core_entry::entry::Entry;
use transition_core_entry::expansion::Expansion;
use transition_core_entry::expansion::parts::ExpansionParts;
use transition_core_generation::cost::Cost;

use crate::Error;
use crate::composition::Composition;
use crate::current::generation::CurrentGeneration;
use crate::entry_placement::EntryPlacement;
use crate::error::file_system_error;
use crate::error::profile_error;
use crate::error::record_error;
use crate::error::state_error;
use crate::port::file_system::FileSystem;
use crate::port::profile_store::ProfileStore;
use crate::port::program_runner::ProgramRunner;
use crate::port::record_reader::RecordReader;
use crate::port::state_store::StateStore;
use parts::SynchronizerParts;

pub(crate) struct Synchronizer<'ports, C: Composition> {
    file_system: &'ports C::FileSystem,
    record_reader: &'ports C::RecordReader,
    state_store: &'ports C::StateStore,
    profile_store: &'ports C::ProfileStore,
    program_runner: &'ports C::ProgramRunner,
}

impl<'ports, C: Composition> From<SynchronizerParts<'ports, C>> for Synchronizer<'ports, C> {
    fn from(parts: SynchronizerParts<'ports, C>) -> Self {
        let SynchronizerParts {
            file_system,
            record_reader,
            state_store,
            profile_store,
            program_runner,
        } = parts;
        Self {
            file_system,
            record_reader,
            state_store,
            profile_store,
            program_runner,
        }
    }
}

pub(crate) fn record_path(generation: &str, record_name: &str) -> String {
    format!("{generation}/{record_name}")
}

impl<C: Composition> Synchronizer<'_, C> {
    pub(crate) fn try_read_stated_entries(&self, generation: &str) -> Result<Vec<Entry>, Error> {
        let path = record_path(generation, "configuration");
        self.record_reader
            .try_read_entries(&path)
            .map_err(|error| record_error(&path, &error))
    }

    pub(crate) fn try_synchronize_entries(&self, stated_entries: &[Entry]) -> Result<(), Error> {
        let desired_entries = self.try_expand_entries(stated_entries)?;
        let previous_entries = self
            .state_store
            .try_read_managed_entries()
            .map_err(|error| state_error(&error))?;
        let managed_entries = desired_entries.clone();
        let placement = EntryPlacement::from(self.file_system);
        placement.try_place_entries(desired_entries, previous_entries)?;
        self.state_store
            .try_write_managed_entries(&managed_entries)
            .map_err(|error| state_error(&error))
    }

    pub(crate) fn try_mark_current_generation(&self, generation: &str) -> Result<(), Error> {
        self.state_store
            .try_mark_current_generation(generation)
            .map_err(|error| state_error(&error))
    }

    pub(crate) fn try_read_change_cost(&self, generation: &str) -> Result<Cost, Error> {
        let next_manifest_path = record_path(generation, "manifest");
        let next_manifest = self
            .record_reader
            .try_read_manifest(&next_manifest_path)
            .map_err(|error| record_error(&next_manifest_path, &error))?;
        let current = self.try_read_current_generation()?;
        match current {
            CurrentGeneration::Absence => Ok(Cost::Activation),
            CurrentGeneration::Presence { path } => {
                let current_manifest_path = record_path(&path, "manifest");
                let current_manifest = self
                    .record_reader
                    .try_read_manifest(&current_manifest_path)
                    .map_err(|error| record_error(&current_manifest_path, &error))?;
                Ok(current_manifest.change_cost(&next_manifest))
            }
        }
    }

    pub(crate) fn try_complete_program(
        &self,
        generation: &str,
        program_name: &str,
    ) -> Result<(), Error> {
        let program_path = record_path(generation, program_name);
        let arguments = Vec::new();
        self.program_runner
            .try_complete_program(&program_path, &arguments)
            .map_err(|error| Error::Program {
                path: program_path.clone(),
                description: error.to_string(),
            })
    }

    pub(crate) fn try_read_current_generation(&self) -> Result<CurrentGeneration, Error> {
        self.state_store
            .try_read_current_generation()
            .map_err(|error| state_error(&error))
    }

    pub(crate) fn try_find_previous_generation(
        &self,
        current_generation: &str,
    ) -> Result<String, Error> {
        let generations = self
            .profile_store
            .try_list_generations()
            .map_err(|error| profile_error(&error))?;
        let maybe_current_position = generations
            .iter()
            .position(|generation| generation == current_generation);
        let maybe_previous = match maybe_current_position {
            Some(position) => position
                .checked_sub(1)
                .and_then(|previous_position| generations.get(previous_position)),
            None => generations.last(),
        };
        maybe_previous
            .cloned()
            .ok_or(Error::PreviousGenerationAbsence)
    }

    fn try_expand_entries(&self, entries: &[Entry]) -> Result<Vec<Entry>, Error> {
        let mut entry_names = BTreeMap::new();
        loop {
            let parts = ExpansionParts {
                entries: entries.to_owned(),
                entry_names: entry_names.clone(),
            };
            let expansion = Expansion::from(parts);
            if expansion.unread_mirrors().is_empty() {
                return Ok(expansion.entries().to_vec());
            }
            for mirror in expansion.unread_mirrors() {
                let Content::Mirror { source } = mirror.content() else {
                    continue;
                };
                let names = self
                    .file_system
                    .try_read_entry_names(source)
                    .map_err(|error| file_system_error(source, &error))?;
                entry_names.insert(mirror.path().to_owned(), names);
            }
        }
    }
}
