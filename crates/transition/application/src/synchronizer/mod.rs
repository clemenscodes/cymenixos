pub(crate) mod home_operations;
pub(crate) mod parts;

use std::collections::BTreeMap;
use std::collections::BTreeSet;

use transition_core_entry::expansion::Expansion;
use transition_core_entry::expansion::parts::ExpansionParts;

use crate::Error;
use crate::activation_occasion::ActivationOccasion;
use crate::composition::Composition;
use crate::current::generation::CurrentGeneration;
use crate::entry::Entry;
use crate::entry::content::Content;
use crate::entry_creation::EntryCreation;
use crate::error::file_system_error;
use crate::error::profile_error;
use crate::error::record_error;
use crate::error::state_error;
use crate::generation::cost::Cost;
use crate::package::location::PackageLocation;
use crate::package::locations::PackageLocations;
use crate::package_materialization::PackageMaterialization;
use crate::package_materialization::entry_sources;
use crate::package_materialization::parts::PackageMaterializationParts;
use crate::package_materialization::relocate_entry;
use crate::package_materialization::summary::PackageSummary;
use crate::package_materialization::summary::PackageSummaryParts;
use crate::port::file_system::FileSystem;
use crate::port::profile_store::ProfileStore;
use crate::port::program_runner::ProgramRunner;
use crate::port::record_reader::RecordReader;
use crate::port::state_store::StateStore;
use home_operations::SynchronizationOutcome;
use parts::SynchronizerParts;

pub(crate) struct Synchronizer<'ports, C: Composition> {
    file_system: &'ports C::FileSystem,
    record_reader: &'ports C::RecordReader,
    state_store: &'ports C::StateStore,
    profile_store: &'ports C::ProfileStore,
    program_runner: &'ports C::ProgramRunner,
    package_store: &'ports C::PackageStore,
    hash_function: &'ports C::HashFunction,
    activity_log: &'ports C::ActivityLog,
}

impl<'ports, C: Composition> From<SynchronizerParts<'ports, C>> for Synchronizer<'ports, C> {
    fn from(parts: SynchronizerParts<'ports, C>) -> Self {
        let SynchronizerParts {
            file_system,
            record_reader,
            state_store,
            profile_store,
            program_runner,
            package_store,
            hash_function,
            activity_log,
        } = parts;
        Self {
            file_system,
            record_reader,
            state_store,
            profile_store,
            program_runner,
            package_store,
            hash_function,
            activity_log,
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

    pub(crate) fn try_synchronize_entries(
        &self,
        stated_entries: &[Entry],
        generation: &str,
        occasion: ActivationOccasion,
        homes: &[String],
        tree_sources: &BTreeSet<String>,
    ) -> Result<SynchronizationOutcome, Error> {
        let expanded_entries = self.try_expand_entries(stated_entries)?;
        let previous_entries = self
            .state_store
            .try_read_managed_entries()
            .map_err(|error| state_error(&error))?;
        let previous_locations = self
            .state_store
            .try_read_package_locations()
            .map_err(|error| state_error(&error))?;
        let materialization = PackageMaterialization::<C>::from(PackageMaterializationParts {
            file_system: self.file_system,
            package_store: self.package_store,
            hash_function: self.hash_function,
            activity_log: self.activity_log,
            tree_sources,
        });
        let mut sources = entry_sources(&expanded_entries);
        sources.push(generation.to_owned());
        let is_present_start = occasion == ActivationOccasion::Start
            && previous_locations
                .maybe_hierarchy_path(generation)
                .is_some();
        let current_locations = if is_present_start {
            previous_locations.clone()
        } else {
            materialization.try_write_packages(&sources, &previous_locations, occasion)?
        };
        let present_locations = PackageLocations::from(
            previous_locations
                .locations()
                .into_iter()
                .chain(current_locations.locations())
                .collect::<BTreeMap<String, PackageLocation>>(),
        );
        self.state_store
            .try_write_package_locations(&present_locations)
            .map_err(|error| state_error(&error))?;
        let desired_entries: Vec<Entry> = expanded_entries
            .iter()
            .map(|entry| relocate_entry(entry, &current_locations))
            .collect();
        let managed_entries = desired_entries.clone();
        let creation = EntryCreation::from(self.file_system);
        let home_operations =
            creation.try_write_entries(desired_entries, previous_entries, homes)?;
        self.state_store
            .try_write_managed_entries(&managed_entries)
            .map_err(|error| state_error(&error))?;
        let (retained_locations, package_removals) = match occasion {
            ActivationOccasion::Start => {
                let package_removals =
                    materialization.try_remove_packages(&present_locations, &current_locations)?;
                (current_locations.clone(), package_removals)
            }
            ActivationOccasion::Switch => (present_locations, 0),
        };
        let tree_paths: Vec<String> = tree_sources
            .iter()
            .filter_map(|source| {
                current_locations
                    .maybe_location(source)
                    .or_else(|| previous_locations.maybe_location(source))
                    .map(|location| location.path())
            })
            .collect();
        let retained_paths = retained_location_paths(
            occasion,
            &previous_locations,
            &current_locations,
            &tree_paths,
        );
        let undeclared_removals =
            materialization.try_remove_undeclared_paths(&managed_entries, &retained_paths)?;
        let removals = package_removals + undeclared_removals;
        self.state_store
            .try_write_package_locations(&retained_locations)
            .map_err(|error| state_error(&error))?;
        let creations = current_locations
            .locations()
            .keys()
            .filter(|source| previous_locations.maybe_location(source).is_none())
            .count();
        let package_summary = PackageSummary::from(PackageSummaryParts {
            packages: current_locations.locations().len(),
            creations,
            removals,
        });
        Ok(SynchronizationOutcome {
            package_summary,
            home_operations,
        })
    }

    pub(crate) fn try_write_generation_packages(
        &self,
        generation: &str,
        tree_sources: &BTreeSet<String>,
    ) -> Result<PackageSummary, Error> {
        let previous_locations = self
            .state_store
            .try_read_package_locations()
            .map_err(|error| state_error(&error))?;
        let materialization = PackageMaterialization::<C>::from(PackageMaterializationParts {
            file_system: self.file_system,
            package_store: self.package_store,
            hash_function: self.hash_function,
            activity_log: self.activity_log,
            tree_sources,
        });
        let current_locations = materialization.try_write_packages(
            &[generation.to_owned()],
            &previous_locations,
            ActivationOccasion::Switch,
        )?;
        self.state_store
            .try_write_package_locations(&current_locations)
            .map_err(|error| state_error(&error))?;
        let creations = current_locations
            .locations()
            .keys()
            .filter(|source| previous_locations.maybe_location(source).is_none())
            .count();
        Ok(PackageSummary::from(PackageSummaryParts {
            packages: current_locations.locations().len(),
            creations,
            removals: 0,
        }))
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
        let store_path = record_path(generation, program_name);
        let locations = self
            .state_store
            .try_read_package_locations()
            .map_err(|error| state_error(&error))?;
        let program_path = locations
            .maybe_hierarchy_path(&store_path)
            .unwrap_or(store_path);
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

    pub(crate) fn try_expand_entries(&self, entries: &[Entry]) -> Result<Vec<Entry>, Error> {
        let core_entries: Vec<_> = entries.iter().cloned().map(Into::into).collect();
        let mut entry_names = BTreeMap::new();
        loop {
            let parts = ExpansionParts {
                entries: core_entries.clone(),
                entry_names: entry_names.clone(),
            };
            let expansion = Expansion::from(parts);
            if expansion.unread_mirrors().is_empty() {
                let expanded_entries = expansion.entries().iter().cloned();
                return Ok(expanded_entries.map(Entry::from).collect());
            }
            for unread_mirror in expansion.unread_mirrors() {
                let mirror = Entry::from(unread_mirror.clone());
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

fn retained_location_paths(
    occasion: ActivationOccasion,
    previous_locations: &PackageLocations,
    current_locations: &PackageLocations,
    trees: &[String],
) -> BTreeSet<String> {
    let locations = current_locations.locations();
    let current_paths = locations
        .values()
        .map(PackageLocation::path)
        .chain(trees.iter().cloned());
    match occasion {
        ActivationOccasion::Start => current_paths.collect(),
        ActivationOccasion::Switch => previous_locations
            .locations()
            .values()
            .map(PackageLocation::path)
            .chain(current_paths)
            .collect(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::package::digest::PackageDigest;
    use crate::package::location::PackageLocationParts;

    const SOURCE: &str = "/nix/store/00000000000000000000000000000001-polkit-127";
    const TREE: &str = "/usr/lib/00000000000000000000000000000002-desktop";

    fn locations_factory(digest_byte: u8) -> PackageLocations {
        let location = PackageLocation::from(PackageLocationParts {
            digest: PackageDigest::from(&[digest_byte; 32]),
            name: "polkit-127".to_owned(),
        });
        PackageLocations::from(BTreeMap::from([(SOURCE.to_owned(), location)]))
    }

    fn location_path(locations: &PackageLocations) -> String {
        locations
            .locations()
            .values()
            .map(PackageLocation::path)
            .next()
            .unwrap_or_default()
    }

    #[test]
    fn a_switch_retains_the_previous_location_of_a_package_whose_location_changed() {
        let previous_locations = locations_factory(1);
        let current_locations = locations_factory(2);

        let retained_paths = retained_location_paths(
            ActivationOccasion::Switch,
            &previous_locations,
            &current_locations,
            &[TREE.to_owned()],
        );

        assert_eq!(
            retained_paths,
            BTreeSet::from([
                location_path(&previous_locations),
                location_path(&current_locations),
                TREE.to_owned(),
            ])
        );
    }

    #[test]
    fn a_start_retains_only_the_current_location_of_every_package() {
        let previous_locations = locations_factory(1);
        let current_locations = locations_factory(2);

        let retained_paths = retained_location_paths(
            ActivationOccasion::Start,
            &previous_locations,
            &current_locations,
            &[TREE.to_owned()],
        );

        assert_eq!(
            retained_paths,
            BTreeSet::from([location_path(&current_locations), TREE.to_owned()])
        );
    }
}
