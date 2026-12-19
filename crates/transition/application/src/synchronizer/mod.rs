pub(crate) mod home_operations;
pub(crate) mod parts;

use std::collections::BTreeMap;
use std::collections::BTreeSet;

use transition_core_entry::content::Content;
use transition_core_entry::entry::Entry;
use transition_core_entry::expansion::Expansion;
use transition_core_entry::expansion::parts::ExpansionParts;
use transition_core_generation::cost::Cost;
use transition_core_package::place::PackagePlace;
use transition_core_package::places::PackagePlaces;

use crate::Error;
use crate::activation_occasion::ActivationOccasion;
use crate::composition::Composition;
use crate::current::generation::CurrentGeneration;
use crate::entry_placement::EntryPlacement;
use crate::error::file_system_error;
use crate::error::profile_error;
use crate::error::record_error;
use crate::error::state_error;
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
        let previous_places = self
            .state_store
            .try_read_package_places()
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
        let is_placed_start = occasion == ActivationOccasion::Start
            && previous_places.maybe_hierarchy_path(generation).is_some();
        let current_places = if is_placed_start {
            previous_places.clone()
        } else {
            materialization.try_place_packages(&sources, &previous_places, occasion)?
        };
        let placed_places = PackagePlaces::from(
            previous_places
                .places()
                .iter()
                .chain(current_places.places())
                .map(|(source, place)| (source.clone(), place.clone()))
                .collect::<BTreeMap<String, PackagePlace>>(),
        );
        self.state_store
            .try_write_package_places(&placed_places)
            .map_err(|error| state_error(&error))?;
        let desired_entries: Vec<Entry> = expanded_entries
            .iter()
            .map(|entry| relocate_entry(entry, &current_places))
            .collect();
        let managed_entries = desired_entries.clone();
        let placement = EntryPlacement::from(self.file_system);
        let home_operations =
            placement.try_place_entries(desired_entries, previous_entries, homes)?;
        self.state_store
            .try_write_managed_entries(&managed_entries)
            .map_err(|error| state_error(&error))?;
        let (kept_places, package_removals) = match occasion {
            ActivationOccasion::Start => {
                let package_removals =
                    materialization.try_remove_packages(&placed_places, &current_places)?;
                (current_places.clone(), package_removals)
            }
            ActivationOccasion::Switch => (placed_places, 0),
        };
        let tree_paths: Vec<String> = tree_sources
            .iter()
            .filter_map(|source| {
                current_places
                    .maybe_place(source)
                    .or_else(|| previous_places.maybe_place(source))
                    .map(PackagePlace::path)
            })
            .collect();
        let kept_paths = kept_place_paths(occasion, &previous_places, &current_places, &tree_paths);
        let undeclared_removals =
            materialization.try_remove_undeclared_paths(&managed_entries, &kept_paths)?;
        let removals = package_removals + undeclared_removals;
        self.state_store
            .try_write_package_places(&kept_places)
            .map_err(|error| state_error(&error))?;
        let placements = current_places
            .places()
            .keys()
            .filter(|source| previous_places.maybe_place(source).is_none())
            .count();
        let package_summary = PackageSummary::from(PackageSummaryParts {
            packages: current_places.places().len(),
            placements,
            removals,
        });
        Ok(SynchronizationOutcome {
            package_summary,
            home_operations,
        })
    }

    pub(crate) fn try_place_generation_packages(
        &self,
        generation: &str,
        tree_sources: &BTreeSet<String>,
    ) -> Result<PackageSummary, Error> {
        let previous_places = self
            .state_store
            .try_read_package_places()
            .map_err(|error| state_error(&error))?;
        let materialization = PackageMaterialization::<C>::from(PackageMaterializationParts {
            file_system: self.file_system,
            package_store: self.package_store,
            hash_function: self.hash_function,
            activity_log: self.activity_log,
            tree_sources,
        });
        let current_places = materialization.try_place_packages(
            &[generation.to_owned()],
            &previous_places,
            ActivationOccasion::Switch,
        )?;
        self.state_store
            .try_write_package_places(&current_places)
            .map_err(|error| state_error(&error))?;
        let placements = current_places
            .places()
            .keys()
            .filter(|source| previous_places.maybe_place(source).is_none())
            .count();
        Ok(PackageSummary::from(PackageSummaryParts {
            packages: current_places.places().len(),
            placements,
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
        let places = self
            .state_store
            .try_read_package_places()
            .map_err(|error| state_error(&error))?;
        let program_path = places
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

fn kept_place_paths(
    occasion: ActivationOccasion,
    previous_places: &PackagePlaces,
    current_places: &PackagePlaces,
    trees: &[String],
) -> BTreeSet<String> {
    let current_paths = current_places
        .places()
        .values()
        .map(PackagePlace::path)
        .chain(trees.iter().cloned());
    match occasion {
        ActivationOccasion::Start => current_paths.collect(),
        ActivationOccasion::Switch => previous_places
            .places()
            .values()
            .map(PackagePlace::path)
            .chain(current_paths)
            .collect(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_core_package::digest::PackageDigest;
    use transition_core_package::place::PackagePlaceParts;

    const SOURCE: &str = "/nix/store/00000000000000000000000000000001-polkit-127";
    const TREE: &str = "/usr/lib/00000000000000000000000000000002-desktop";

    fn places_factory(digest_byte: u8) -> PackagePlaces {
        let place = PackagePlace::from(PackagePlaceParts {
            digest: PackageDigest::from(&[digest_byte; 32]),
            name: "polkit-127".to_owned(),
        });
        PackagePlaces::from(BTreeMap::from([(SOURCE.to_owned(), place)]))
    }

    fn place_path(places: &PackagePlaces) -> String {
        places
            .places()
            .values()
            .map(PackagePlace::path)
            .next()
            .unwrap_or_default()
    }

    #[test]
    fn a_switch_keeps_the_previous_place_of_a_package_whose_place_changed() {
        let previous_places = places_factory(1);
        let current_places = places_factory(2);

        let kept_paths = kept_place_paths(
            ActivationOccasion::Switch,
            &previous_places,
            &current_places,
            &[TREE.to_owned()],
        );

        assert_eq!(
            kept_paths,
            BTreeSet::from([
                place_path(&previous_places),
                place_path(&current_places),
                TREE.to_owned(),
            ])
        );
    }

    #[test]
    fn a_start_keeps_only_the_current_place_of_every_package() {
        let previous_places = places_factory(1);
        let current_places = places_factory(2);

        let kept_paths = kept_place_paths(
            ActivationOccasion::Start,
            &previous_places,
            &current_places,
            &[TREE.to_owned()],
        );

        assert_eq!(
            kept_paths,
            BTreeSet::from([place_path(&current_places), TREE.to_owned()])
        );
    }
}
