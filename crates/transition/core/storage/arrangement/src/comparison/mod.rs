use alloc::vec::Vec;
use core::cmp::Ordering;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;
use transition_core_storage_inventory::entry::Entry;
use transition_core_storage_inventory::inventory::Inventory;
use transition_core_storage_partition::identifier::Identifier;
use transition_core_storage_partition::name::Name;
use transition_core_storage_partition::preservation::Preservation;
use transition_core_storage_table::reference::Reference;
use transition_core_storage_table::scheme::identity::Identity;
use transition_core_storage_table::table::Table;

use crate::Error;
use crate::arrangement::Arrangement;
use crate::layout::Layout;
use crate::layout::parts::LayoutParts;
use crate::observation::Observation;
use crate::slot::Slot;
use crate::state::State;
use crate::verdict::Verdict;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Comparison {
    observations: Vec<Observation>,
    verdict: Verdict,
}

impl TryFrom<LayoutParts<'_>> for Comparison {
    type Error = Error;

    fn try_from(parts: LayoutParts<'_>) -> Result<Self, Self::Error> {
        let LayoutParts {
            table, inventory, ..
        } = parts;
        let observations = match Layout::try_from(parts) {
            Ok(layout) => Self::layout_observations(&layout, inventory),
            Err(Error::ForeignAbsence { .. }) => Self::absence_observations(table, inventory),
            Err(
                error @ (Error::Capacity { .. }
                | Error::Overflow { .. }
                | Error::Overlap { .. }
                | Error::Space { .. }
                | Error::ShareMinimum { .. }
                | Error::Exhaustion { .. }
                | Error::Limit { .. }),
            ) => return Err(error),
        };
        let verdict = Verdict::from(observations.as_slice());
        Ok(Self {
            observations,
            verdict,
        })
    }
}

impl Comparison {
    #[must_use]
    pub fn observations(&self) -> &[Observation] {
        &self.observations
    }

    #[must_use]
    pub fn verdict(&self) -> Verdict {
        self.verdict
    }

    fn absence_observations(table: &Table, inventory: &Inventory) -> Vec<Observation> {
        table
            .partitions()
            .iter()
            .map(|partition| {
                let name = partition.name().clone();
                match partition.preservation() {
                    Preservation::Foreign => Observation::Foreign {
                        name,
                        state: State::Contradiction,
                    },
                    Preservation::Creation { .. } => {
                        let identity = table.scheme().identity();
                        let reference = table.reference();
                        let counterpart = inventory.entries().iter().any(|entry| {
                            Self::correspondence(
                                identity,
                                reference,
                                partition.identifier(),
                                partition.name(),
                                entry,
                            )
                        });
                        let state = if counterpart {
                            State::Contradiction
                        } else {
                            State::Absent
                        };
                        Observation::Creation { name, state }
                    }
                }
            })
            .collect()
    }

    fn layout_observations(layout: &Layout, inventory: &Inventory) -> Vec<Observation> {
        let arrangements = layout.arrangements();
        match inventory {
            Inventory::Table {
                designation,
                entries,
            } if designation == layout.scheme().designation() => {
                let mut observations: Vec<Observation> = arrangements
                    .iter()
                    .map(|arrangement| {
                        let state = Self::arrangement_state(layout, arrangement, entries);
                        Self::observation(arrangement, state)
                    })
                    .collect();
                for entry in entries {
                    let claim = arrangements.iter().any(|arrangement| {
                        Self::arrangement_correspondence(layout, arrangement, entry)
                    });
                    if !claim && !Self::extension_agreement(layout, entry) {
                        let node = entry.node().clone();
                        observations.push(Observation::Node {
                            node,
                            state: State::Contradiction,
                        });
                    }
                }
                observations
            }
            Inventory::Table { .. } => arrangements
                .iter()
                .map(|arrangement| Self::observation(arrangement, State::Contradiction))
                .collect(),
            Inventory::Absence => arrangements
                .iter()
                .map(|arrangement| {
                    let state = match arrangement.preservation() {
                        Preservation::Creation { .. } => State::Absent,
                        Preservation::Foreign => State::Contradiction,
                    };
                    Self::observation(arrangement, state)
                })
                .collect(),
        }
    }

    fn observation(arrangement: &Arrangement, state: State) -> Observation {
        let name = arrangement.name().clone();
        match arrangement.preservation() {
            Preservation::Creation { .. } => Observation::Creation { name, state },
            Preservation::Foreign => Observation::Foreign { name, state },
        }
    }

    fn arrangement_state(layout: &Layout, arrangement: &Arrangement, entries: &[Entry]) -> State {
        let maybe_entry = entries
            .iter()
            .find(|entry| Self::arrangement_correspondence(layout, arrangement, entry));
        let Some(entry) = maybe_entry else {
            return match arrangement.preservation() {
                Preservation::Creation { .. } => State::Absent,
                Preservation::Foreign => State::Contradiction,
            };
        };
        let expected_extent = arrangement.extent();
        let existing_extent = entry.extent();
        let name_agreement = match layout.scheme().identity() {
            Identity::Stored => entry.maybe_name() == arrangement.maybe_table_name(),
            Identity::Positional => true,
        };
        if entry.type_code() != arrangement.type_code()
            || existing_extent.start() != expected_extent.start()
            || !name_agreement
        {
            return State::Contradiction;
        }
        let existing_count = existing_extent.sector_count();
        let expected_count = expected_extent.sector_count();
        match existing_count.cmp(&expected_count) {
            Ordering::Equal => State::Present,
            Ordering::Greater => State::Contradiction,
            Ordering::Less => {
                if Self::growth_room(layout, entry, entries, arrangement) {
                    State::Growth
                } else {
                    State::Contradiction
                }
            }
        }
    }

    fn arrangement_correspondence(
        layout: &Layout,
        arrangement: &Arrangement,
        entry: &Entry,
    ) -> bool {
        let identity = layout.scheme().identity();
        let reference = layout.reference();
        Self::correspondence(
            identity,
            reference,
            arrangement.identifier(),
            arrangement.name(),
            entry,
        )
    }

    fn correspondence(
        identity: Identity,
        reference: Reference,
        identifier: &Identifier,
        name: &Name,
        entry: &Entry,
    ) -> bool {
        match identity {
            Identity::Positional => entry.identifier() == identifier,
            Identity::Stored => match reference {
                Reference::Identifier => entry.identifier() == identifier,
                Reference::Label => entry.maybe_name() == Some(name),
            },
        }
    }

    fn growth_room(
        layout: &Layout,
        entry: &Entry,
        entries: &[Entry],
        arrangement: &Arrangement,
    ) -> bool {
        let maybe_extension_code = layout.scheme().slots().maybe_extension();
        let existing_end = entry.extent().end();
        let expected_end = arrangement.extent().end();
        entries.iter().all(|neighbor| {
            let neighbor_extent = neighbor.extent();
            neighbor == entry
                || Some(neighbor.type_code()) == maybe_extension_code
                || neighbor_extent.end() <= existing_end
                || neighbor_extent.start() >= expected_end
        })
    }

    fn extension_agreement(layout: &Layout, entry: &Entry) -> bool {
        let existing_extent = entry.extent();
        layout.slots().iter().any(|slot| match slot {
            Slot::Extension { extent, type_code } => {
                type_code == entry.type_code()
                    && extent.start() == existing_extent.start()
                    && existing_extent.sector_count() <= extent.sector_count()
            }
            Slot::Partition { .. } => false,
        })
    }
}

impl Layer for Comparison {
    type Layer = DomainLayer;
}

impl ValueObject for Comparison {}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::boxed::Box;
    use alloc::format;
    use alloc::string::String;
    use alloc::string::ToString;
    use alloc::vec;
    use transition_core_storage_disk::disk::Disk;
    use transition_core_storage_disk::extent::Extent;
    use transition_core_storage_disk::extent::parts::ExtentParts;
    use transition_core_storage_inventory::entry::parts::EntryParts;
    use transition_core_storage_partition::partition::Partition;
    use transition_core_storage_partition::type_code::TypeCode;
    use transition_core_storage_table::designation::Designation;

    use crate::fixture;
    use crate::fixture::GIBIBYTE;

    type Outcome = Result<(), Box<dyn core::error::Error>>;

    fn system_table() -> Table {
        let partitions = vec![
            fixture::creation_factory("efi_system", "efi-code", fixture::amount(100)),
            fixture::creation_factory("root", "data-code", fixture::share(50, 1)),
            fixture::creation_factory("home", "data-code", fixture::whole()),
        ];
        let scheme = fixture::unbounded_scheme();
        fixture::table_factory(scheme, partitions)
    }

    fn system_layout(table: &Table, disk: Disk) -> Result<Layout, Error> {
        let inventory = Inventory::Absence;
        let parts = LayoutParts {
            table,
            disk,
            inventory: &inventory,
        };
        Layout::try_from(parts)
    }

    fn comparison_factory(
        table: &Table,
        disk: Disk,
        inventory: &Inventory,
    ) -> Result<Comparison, Error> {
        let parts = LayoutParts {
            table,
            disk,
            inventory,
        };
        Comparison::try_from(parts)
    }

    fn lines(comparison: &Comparison) -> Vec<String> {
        comparison
            .observations()
            .iter()
            .map(Observation::to_string)
            .collect()
    }

    #[test]
    fn a_table_that_matches_the_layout_is_present_and_an_agreement() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let table = system_table();
        let layout = system_layout(&table, disk)?;
        let entry_parts = fixture::entry_parts(&layout);
        let inventory = fixture::mirror_inventory(&layout, entry_parts);

        let comparison = comparison_factory(&table, disk, &inventory)?;

        let expectation = vec!["efi_system present", "root present", "home present"];
        assert_eq!(lines(&comparison), expectation);
        assert_eq!(comparison.verdict(), Verdict::Agreement);
        Ok(())
    }

    #[test]
    fn a_table_referenced_by_label_ignores_the_identifiers_of_the_disk() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let partitions = system_table().partitions().to_vec();
        let scheme = fixture::unbounded_scheme();
        let table = fixture::reference_table_factory(scheme, partitions, Reference::Label);
        let layout = system_layout(&table, disk)?;
        let mut entry_parts = fixture::entry_parts(&layout);
        for parts in &mut entry_parts {
            let identifier_text = format!("installer-{}", parts.position);
            parts.identifier = Identifier::from(identifier_text);
        }
        let inventory = fixture::mirror_inventory(&layout, entry_parts);

        let comparison = comparison_factory(&table, disk, &inventory)?;

        let expectation = vec!["efi_system present", "root present", "home present"];
        assert_eq!(lines(&comparison), expectation);
        assert_eq!(comparison.verdict(), Verdict::Agreement);
        Ok(())
    }

    #[test]
    fn a_table_referenced_by_label_misses_a_partition_whose_name_differs() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let partitions = system_table().partitions().to_vec();
        let scheme = fixture::unbounded_scheme();
        let table = fixture::reference_table_factory(scheme, partitions, Reference::Label);
        let layout = system_layout(&table, disk)?;
        let mut entry_parts = fixture::entry_parts(&layout);
        if let Some(last_parts) = entry_parts.last_mut() {
            last_parts.name = Some(Name::from("data"));
        }
        let inventory = fixture::mirror_inventory(&layout, entry_parts);

        let comparison = comparison_factory(&table, disk, &inventory)?;

        let expectation = vec![
            "efi_system present",
            "root present",
            "home absent",
            "/dev/vda3 contradiction",
        ];
        assert_eq!(lines(&comparison), expectation);
        assert_eq!(comparison.verdict(), Verdict::Contradiction);
        Ok(())
    }

    #[test]
    fn a_table_referenced_by_identifier_misses_partitions_whose_identifiers_differ() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let table = system_table();
        let layout = system_layout(&table, disk)?;
        let mut entry_parts = fixture::entry_parts(&layout);
        for parts in &mut entry_parts {
            let identifier_text = format!("installer-{}", parts.position);
            parts.identifier = Identifier::from(identifier_text);
        }
        let inventory = fixture::mirror_inventory(&layout, entry_parts);

        let comparison = comparison_factory(&table, disk, &inventory)?;

        assert_eq!(comparison.verdict(), Verdict::Contradiction);
        Ok(())
    }

    #[test]
    fn a_disk_without_a_table_is_absent_and_an_absence() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let table = system_table();

        let comparison = comparison_factory(&table, disk, &Inventory::Absence)?;

        let expectation = vec!["efi_system absent", "root absent", "home absent"];
        assert_eq!(lines(&comparison), expectation);
        assert_eq!(comparison.verdict(), Verdict::Absence);
        Ok(())
    }

    #[test]
    fn a_changed_identifier_is_an_absence_beside_an_unnamed_node_in_contradiction() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let table = system_table();
        let layout = system_layout(&table, disk)?;
        let mut entry_parts = fixture::entry_parts(&layout);
        if let Some(first_parts) = entry_parts.first_mut() {
            first_parts.identifier = Identifier::from("changed");
        }
        let inventory = fixture::mirror_inventory(&layout, entry_parts);

        let comparison = comparison_factory(&table, disk, &inventory)?;

        let expectation = vec![
            "efi_system absent",
            "root present",
            "home present",
            "/dev/vda1 contradiction",
        ];
        assert_eq!(lines(&comparison), expectation);
        assert_eq!(comparison.verdict(), Verdict::Contradiction);
        Ok(())
    }

    #[test]
    fn a_smaller_last_partition_with_free_space_after_it_is_a_growth() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let table = system_table();
        let layout = system_layout(&table, disk)?;
        let mut entry_parts = fixture::entry_parts(&layout);
        if let Some(last_parts) = entry_parts.last_mut() {
            let start = last_parts.extent.start();
            let extent_parts = ExtentParts {
                start,
                sector_count: 2048,
            };
            last_parts.extent = Extent::from(extent_parts);
        }
        let inventory = fixture::mirror_inventory(&layout, entry_parts);

        let comparison = comparison_factory(&table, disk, &inventory)?;

        let expectation = vec!["efi_system present", "root present", "home growth"];
        assert_eq!(lines(&comparison), expectation);
        assert_eq!(comparison.verdict(), Verdict::Growth);
        Ok(())
    }

    #[test]
    fn a_partition_larger_than_expected_is_a_contradiction() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let table = system_table();
        let layout = system_layout(&table, disk)?;
        let mut entry_parts = fixture::entry_parts(&layout);
        if let Some(first_parts) = entry_parts.first_mut() {
            let extent_parts = ExtentParts {
                start: 2048,
                sector_count: 409_600,
            };
            first_parts.extent = Extent::from(extent_parts);
        }
        let inventory = fixture::mirror_inventory(&layout, entry_parts);

        let comparison = comparison_factory(&table, disk, &inventory)?;

        let expectation = vec!["efi_system contradiction", "root present", "home present"];
        assert_eq!(lines(&comparison), expectation);
        assert_eq!(comparison.verdict(), Verdict::Contradiction);
        Ok(())
    }

    #[test]
    fn a_different_type_name_or_start_is_a_contradiction() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let table = system_table();
        let layout = system_layout(&table, disk)?;
        let mut entry_parts = fixture::entry_parts(&layout);
        let changes: [fn(&mut EntryParts); 3] = [
            |parts| parts.type_code = TypeCode::from("changed-code"),
            |parts| parts.name = None,
            |parts| {
                let extent_parts = ExtentParts {
                    start: 4096,
                    sector_count: 2048,
                };
                parts.extent = Extent::from(extent_parts);
            },
        ];
        for (parts, change) in entry_parts.iter_mut().zip(changes) {
            change(parts);
        }
        let inventory = fixture::mirror_inventory(&layout, entry_parts);

        let comparison = comparison_factory(&table, disk, &inventory)?;

        let expectation = vec![
            "efi_system contradiction",
            "root contradiction",
            "home contradiction",
        ];
        assert_eq!(lines(&comparison), expectation);
        Ok(())
    }

    #[test]
    fn some_present_and_some_absent_is_an_incompleteness() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let table = system_table();
        let layout = system_layout(&table, disk)?;
        let mut entry_parts = fixture::entry_parts(&layout);
        entry_parts.truncate(1);
        let inventory = fixture::mirror_inventory(&layout, entry_parts);

        let comparison = comparison_factory(&table, disk, &inventory)?;

        let expectation = vec!["efi_system present", "root absent", "home absent"];
        assert_eq!(lines(&comparison), expectation);
        assert_eq!(comparison.verdict(), Verdict::Incompleteness);
        Ok(())
    }

    #[test]
    fn a_table_of_another_scheme_is_a_contradiction() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let table = system_table();
        let layout = system_layout(&table, disk)?;
        let entry_parts = fixture::entry_parts(&layout);
        let entries = entry_parts.into_iter().map(Entry::from).collect();
        let inventory = Inventory::Table {
            designation: Designation::from("slotted"),
            entries,
        };

        let comparison = comparison_factory(&table, disk, &inventory)?;

        let expectation = vec![
            "efi_system contradiction",
            "root contradiction",
            "home contradiction",
        ];
        assert_eq!(lines(&comparison), expectation);
        assert_eq!(comparison.verdict(), Verdict::Contradiction);
        Ok(())
    }

    #[test]
    fn a_missing_foreign_partition_is_a_contradiction() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let partitions: Vec<Partition> = vec![
            fixture::creation_factory("efi_system", "efi-code", fixture::amount(100)),
            fixture::foreign_factory("windows", "windows-guid"),
        ];
        let scheme = fixture::unbounded_scheme();
        let table = fixture::table_factory(scheme, partitions);

        let comparison = comparison_factory(&table, disk, &Inventory::Absence)?;

        let expectation = vec!["efi_system absent", "windows contradiction"];
        assert_eq!(lines(&comparison), expectation);
        assert_eq!(comparison.verdict(), Verdict::Contradiction);
        Ok(())
    }

    #[test]
    fn a_present_foreign_partition_beside_absent_created_ones_is_an_absence() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let partitions: Vec<Partition> = vec![
            fixture::creation_factory("efi_system", "efi-code", fixture::amount(100)),
            fixture::foreign_factory("windows", "windows-guid"),
        ];
        let scheme = fixture::unbounded_scheme();
        let table = fixture::table_factory(scheme, partitions);
        let windows = fixture::entry_factory(2, 206_848, 409_600, "windows-guid");
        let inventory = fixture::inventory_factory("unbounded", vec![windows]);

        let comparison = comparison_factory(&table, disk, &inventory)?;

        let expectation = vec!["efi_system absent", "windows present"];
        assert_eq!(lines(&comparison), expectation);
        assert_eq!(comparison.verdict(), Verdict::Absence);
        Ok(())
    }

    #[test]
    fn an_extension_that_matches_the_layout_is_no_contradiction() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let partitions = vec![
            fixture::creation_factory("first", "efi-code", fixture::amount(100)),
            fixture::creation_factory("second", "data-code", fixture::amount(100)),
            fixture::creation_factory("third", "data-code", fixture::amount(100)),
            fixture::creation_factory("fourth", "data-code", fixture::amount(100)),
            fixture::creation_factory("fifth", "data-code", fixture::whole()),
        ];
        let scheme = fixture::slotted_scheme();
        let table = fixture::table_factory(scheme, partitions);
        let layout = system_layout(&table, disk)?;
        let entry_parts = fixture::entry_parts(&layout);
        let inventory = fixture::mirror_inventory(&layout, entry_parts);

        let comparison = comparison_factory(&table, disk, &inventory)?;

        assert_eq!(comparison.observations().len(), 5);
        assert_eq!(comparison.verdict(), Verdict::Agreement);
        Ok(())
    }

    #[test]
    fn an_error_of_the_layout_is_an_error_of_the_comparison() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let partitions = vec![fixture::creation_factory(
            "root",
            "data-code",
            fixture::amount(2048),
        )];
        let scheme = fixture::unbounded_scheme();
        let table = fixture::table_factory(scheme, partitions);

        let comparison = comparison_factory(&table, disk, &Inventory::Absence);

        assert!(matches!(comparison, Err(Error::Overflow { .. })));
        Ok(())
    }
}
