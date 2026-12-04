use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;
pub mod parts;

use transition_core_storage_disk::disk::Disk;
use transition_core_storage_disk::extent::Extent;
use transition_core_storage_disk::extent::parts::ExtentParts;
use transition_core_storage_disk::sector_size::SectorSize;
use transition_core_storage_inventory::entry::Entry;
use transition_core_storage_inventory::inventory::Inventory;
use transition_core_storage_partition::identifier::Identifier;
use transition_core_storage_partition::name::Name;
use transition_core_storage_partition::partition::Partition;
use transition_core_storage_partition::preservation::Preservation;
use transition_core_storage_size::quantity::Quantity;
use transition_core_storage_size::share::Share;
use transition_core_storage_size::size::Size;
use transition_core_storage_table::reference::Reference;
use transition_core_storage_table::scheme::Scheme;
use transition_core_storage_table::scheme::identity::Identity;
use transition_core_storage_table::scheme::limit::Limit;
use transition_core_storage_table::table::Table;

use crate::Error;
use crate::area::Area;
use crate::area::parts::AreaParts;
use crate::placement::Placement;
use crate::placement::parts::PlacementParts;
use crate::slot::Slot;
use parts::LayoutParts;

const EXTENSION_NAME: &str = "extended";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Layout {
    scheme: Scheme,
    identifier: Identifier,
    reference: Reference,
    sector_size: SectorSize,
    slots: Vec<Slot>,
}

impl TryFrom<LayoutParts<'_>> for Layout {
    type Error = Error;

    fn try_from(parts: LayoutParts<'_>) -> Result<Self, Self::Error> {
        let LayoutParts {
            table,
            disk,
            inventory,
        } = parts;
        let scheme = table.scheme();
        let area_parts = AreaParts { scheme, disk };
        let area = Area::try_from(area_parts)?;
        let anchors = Self::try_resolve_anchors(table, inventory)?;
        Self::try_confirm_capacity(table, disk, area, &anchors)?;
        let slots = Self::try_place_slots(table, area, &anchors)?;
        Self::try_confirm_limit(scheme, area, &slots)?;
        let layout_scheme = scheme.clone();
        let identifier = table.identifier().clone();
        let reference = table.reference();
        let sector_size = disk.sector_size();
        Ok(Self {
            scheme: layout_scheme,
            identifier,
            reference,
            sector_size,
            slots,
        })
    }
}

impl Layout {
    #[must_use]
    pub fn scheme(&self) -> &Scheme {
        &self.scheme
    }

    #[must_use]
    pub fn identifier(&self) -> &Identifier {
        &self.identifier
    }

    #[must_use]
    pub fn reference(&self) -> Reference {
        self.reference
    }

    #[must_use]
    pub fn sector_size(&self) -> SectorSize {
        self.sector_size
    }

    #[must_use]
    pub fn slots(&self) -> &[Slot] {
        &self.slots
    }

    #[must_use]
    pub fn placements(&self) -> Vec<&Placement> {
        self.slots
            .iter()
            .filter_map(Slot::maybe_placement)
            .collect()
    }

    fn try_resolve_anchors<'inventory>(
        table: &Table,
        inventory: &'inventory Inventory,
    ) -> Result<Vec<Option<&'inventory Entry>>, Error> {
        let scheme = table.scheme();
        let partitions = table.partitions();
        let partition_count = partitions.len();
        let designation = scheme.designation();
        let mut anchors = Vec::new();
        for (index, partition) in partitions.iter().enumerate() {
            let maybe_anchor = match partition.preservation() {
                Preservation::Creation { .. } => None,
                Preservation::Foreign => {
                    let maybe_entry = match scheme.identity() {
                        Identity::Stored => match table.reference() {
                            Reference::Identifier => inventory.maybe_entry(partition.identifier()),
                            Reference::Label => inventory.maybe_entry_with_name(partition.name()),
                        },
                        Identity::Positional => {
                            let position = scheme.slots().position(partition_count, index);
                            inventory.maybe_entry_in_position(position)
                        }
                    };
                    let entry = maybe_entry
                        .filter(|_| inventory.maybe_designation() == Some(designation))
                        .ok_or_else(|| Self::foreign_absence_error(partition))?;
                    Some(entry)
                }
            };
            anchors.push(maybe_anchor);
        }
        Ok(anchors)
    }

    fn foreign_absence_error(partition: &Partition) -> Error {
        let partition_name = partition.name().clone();
        let identifier = partition.identifier().clone();
        Error::ForeignAbsence {
            partition_name,
            identifier,
        }
    }

    fn try_confirm_capacity(
        table: &Table,
        disk: Disk,
        area: Area,
        anchors: &[Option<&Entry>],
    ) -> Result<(), Error> {
        let sector_byte_count = area.sector_size().byte_count();
        let mut need_byte_count = 0u64;
        for (partition, maybe_anchor) in table.partitions().iter().zip(anchors) {
            let sector_count = match maybe_anchor {
                Some(entry) => entry.extent().sector_count(),
                None => match partition.preservation() {
                    Preservation::Creation {
                        size: Size::Amount { quantity },
                    } => quantity.byte_count().div_ceil(sector_byte_count),
                    Preservation::Creation {
                        size: Size::Share { .. },
                    }
                    | Preservation::Foreign => 0,
                },
            };
            let byte_count = area.byte_count(sector_count);
            need_byte_count = need_byte_count.saturating_add(byte_count);
        }
        let usable_count = area.end().saturating_sub(area.first());
        let usable_byte_count = area.byte_count(usable_count);
        if need_byte_count > usable_byte_count {
            let need = Quantity::from(need_byte_count);
            let capacity = disk.capacity();
            return Err(Error::Overflow { need, capacity });
        }
        Ok(())
    }

    fn try_place_slots(
        table: &Table,
        area: Area,
        anchors: &[Option<&Entry>],
    ) -> Result<Vec<Slot>, Error> {
        let scheme = table.scheme();
        let partitions = table.partitions();
        let partition_count = partitions.len();
        let primary_count = scheme.slots().primary_count(partition_count);
        let mut slots = Vec::new();
        let mut boundary = 0u64;
        let mut maybe_exhaustion: Option<&Name> = None;
        for (index, partition) in partitions.iter().enumerate() {
            let maybe_extension = scheme
                .slots()
                .maybe_extension()
                .filter(|_| index == primary_count);
            if let Some(extension) = maybe_extension {
                let floor = boundary.max(area.first());
                let start = area.aligned(floor);
                let sector_count = area.end().saturating_sub(start);
                let extent_parts = ExtentParts {
                    start,
                    sector_count,
                };
                let extent = Extent::from(extent_parts);
                let type_code = extension.clone();
                slots.push(Slot::Extension { extent, type_code });
                boundary = start;
            }
            let position = scheme.slots().position(partition_count, index);
            let floor = if index >= primary_count {
                boundary.saturating_add(1)
            } else {
                boundary.max(area.first())
            };
            let placement = match partition.preservation() {
                Preservation::Foreign => {
                    let maybe_anchor = anchors.get(index).copied().flatten();
                    let entry =
                        maybe_anchor.ok_or_else(|| Self::foreign_absence_error(partition))?;
                    maybe_exhaustion = None;
                    Self::try_place_foreign(partition, entry, boundary, position)?
                }
                Preservation::Creation { size } => {
                    if let Some(predecessor) = maybe_exhaustion {
                        let partition_name = partition.name().clone();
                        let predecessor_name = predecessor.clone();
                        return Err(Error::Exhaustion {
                            partition_name,
                            predecessor_name,
                        });
                    }
                    if let Size::Share {
                        share: Share::Whole,
                    } = size
                    {
                        maybe_exhaustion = Some(partition.name());
                    }
                    let start = area.aligned(floor);
                    let successor_index = index + 1;
                    let area_end = area.end();
                    let span_end = anchors
                        .iter()
                        .skip(successor_index)
                        .flatten()
                        .map(|entry| entry.extent().start())
                        .min()
                        .unwrap_or(area_end);
                    let space = span_end.saturating_sub(start);
                    let sector_count = Self::try_count_sectors(partition, size, space, area)?;
                    let extent_parts = ExtentParts {
                        start,
                        sector_count,
                    };
                    Self::try_place_creation(scheme, partition, extent_parts, position)?
                }
            };
            boundary = placement.extent().end();
            slots.push(Slot::Partition { placement });
        }
        Ok(slots)
    }

    fn try_place_foreign(
        partition: &Partition,
        entry: &Entry,
        boundary: u64,
        position: usize,
    ) -> Result<Placement, Error> {
        let extent = entry.extent();
        let partition_name = partition.name().clone();
        if extent.start() < boundary {
            return Err(Error::Overlap { partition_name });
        }
        let identifier = entry.identifier().clone();
        let type_code = entry.type_code().clone();
        let table_name = entry.maybe_name().cloned();
        let parts = PlacementParts {
            name: partition_name,
            identifier,
            type_code,
            extent,
            position,
            table_name,
            preservation: Preservation::Foreign,
        };
        Ok(Placement::from(parts))
    }

    fn try_place_creation(
        scheme: &Scheme,
        partition: &Partition,
        extent_parts: ExtentParts,
        position: usize,
    ) -> Result<Placement, Error> {
        let kind = partition.kind();
        let partition_name = partition.name().clone();
        let type_code = scheme
            .type_codes()
            .maybe_type_code(kind)
            .cloned()
            .ok_or_else(|| Error::KindRefusal {
                partition_name: partition_name.clone(),
                kind,
                designation: scheme.designation().clone(),
            })?;
        let identifier = partition.identifier().clone();
        let extent = Extent::from(extent_parts);
        let table_name = Some(partition_name.clone());
        let preservation = partition.preservation();
        let parts = PlacementParts {
            name: partition_name,
            identifier,
            type_code,
            extent,
            position,
            table_name,
            preservation,
        };
        Ok(Placement::from(parts))
    }

    fn try_count_sectors(
        partition: &Partition,
        size: Size,
        space: u64,
        area: Area,
    ) -> Result<u64, Error> {
        let sector_byte_count = area.sector_size().byte_count();
        let space_byte_count = area.byte_count(space);
        let space_quantity = Quantity::from(space_byte_count);
        match size {
            Size::Amount { quantity } => {
                let sector_count = quantity.byte_count().div_ceil(sector_byte_count);
                if sector_count > space {
                    let partition_name = partition.name().clone();
                    return Err(Error::Space {
                        partition_name,
                        size: quantity,
                        space: space_quantity,
                    });
                }
                Ok(sector_count)
            }
            Size::Share { share } => {
                let portion = share.portion(space_byte_count);
                let alignment_byte_count = area.alignment_byte_count();
                let rounded_portion = match share {
                    Share::Whole => portion,
                    Share::Fraction { .. } => portion / alignment_byte_count * alignment_byte_count,
                };
                if rounded_portion < alignment_byte_count {
                    let partition_name = partition.name().clone();
                    return Err(Error::ShareMinimum {
                        partition_name,
                        share,
                        space: space_quantity,
                    });
                }
                Ok(rounded_portion / sector_byte_count)
            }
        }
    }

    fn try_confirm_limit(scheme: &Scheme, area: Area, slots: &[Slot]) -> Result<(), Error> {
        match scheme.limit() {
            Limit::Unbounded => Ok(()),
            Limit::Bounded {
                sector_count,
                alternative,
            } => {
                let maybe_excess = slots
                    .iter()
                    .find(|slot| slot.extent().end() > *sector_count);
                match maybe_excess {
                    None => Ok(()),
                    Some(slot) => {
                        let partition_name = match slot {
                            Slot::Partition { placement } => placement.name().clone(),
                            Slot::Extension { .. } => Name::from(EXTENSION_NAME),
                        };
                        let limit_byte_count = area.byte_count(*sector_count);
                        let limit = Quantity::from(limit_byte_count);
                        let designation = scheme.designation().clone();
                        let sector_size = area.sector_size();
                        let alternative_designation = alternative.clone();
                        Err(Error::Limit {
                            partition_name,
                            limit,
                            designation,
                            sector_size,
                            alternative: alternative_designation,
                        })
                    }
                }
            }
        }
    }
}

impl Layer for Layout {
    type Layer = DomainLayer;
}

impl ValueObject for Layout {}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_core_storage_partition::kind::Kind;
    use transition_core_storage_table::designation::Designation;

    use crate::fixture;
    use crate::fixture::GIBIBYTE;

    type Outcome = Result<(), transition_core_storage_disk::Error>;

    fn layout_factory(
        scheme: Scheme,
        partitions: Vec<Partition>,
        disk: Disk,
        inventory: &Inventory,
    ) -> Result<Layout, Error> {
        let table = fixture::table_factory(scheme, partitions);
        let parts = LayoutParts {
            table: &table,
            disk,
            inventory,
        };
        Layout::try_from(parts)
    }

    fn system_partitions() -> Vec<Partition> {
        vec![
            fixture::creation_factory("bios_boot", Kind::BiosBoot, fixture::amount(1)),
            fixture::creation_factory("efi_system", Kind::EfiSystem, fixture::amount(300)),
            fixture::creation_factory("root", Kind::Data, fixture::share(50, 1)),
            fixture::creation_factory("home", Kind::Data, fixture::whole()),
        ]
    }

    #[test]
    fn partitions_follow_each_other_on_boundaries_of_a_mebibyte_before_the_trailer() -> Outcome {
        let disk = fixture::disk_factory(4 * GIBIBYTE, 512)?;
        let scheme = fixture::unbounded_scheme();
        let partitions = system_partitions();

        let layout = layout_factory(scheme, partitions, disk, &Inventory::Absence);

        let extents = layout.map(|placed_layout| fixture::extents(&placed_layout));
        let expectation = vec![
            [2048, 2048],
            [4096, 614_400],
            [618_496, 3_883_008],
            [4_501_504, 3_887_071],
        ];
        assert_eq!(extents, Ok(expectation));
        Ok(())
    }

    #[test]
    fn sectors_of_4096_bytes_align_to_256_sectors() -> Outcome {
        let disk = fixture::disk_factory(4 * GIBIBYTE, 4096)?;
        let scheme = fixture::unbounded_scheme();
        let partitions = system_partitions();

        let layout = layout_factory(scheme, partitions, disk, &Inventory::Absence);

        let extents = layout.map(|placed_layout| fixture::extents(&placed_layout));
        let expectation = vec![
            [256, 256],
            [512, 76_800],
            [77_312, 485_376],
            [562_688, 485_883],
        ];
        assert_eq!(extents, Ok(expectation));
        Ok(())
    }

    #[test]
    fn a_decimal_share_is_rounded_down_to_whole_mebibytes() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let scheme = fixture::unbounded_scheme();
        let partitions = vec![fixture::creation_factory(
            "root",
            Kind::Data,
            fixture::share(333, 10),
        )];

        let layout = layout_factory(scheme, partitions, disk, &Inventory::Absence);

        let extents = layout.map(|placed_layout| fixture::extents(&placed_layout));
        assert_eq!(extents, Ok(vec![[2048, 696_320]]));
        Ok(())
    }

    #[test]
    fn four_slots_take_four_partitions_without_an_extension() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let scheme = fixture::slotted_scheme();
        let partitions = vec![
            fixture::creation_factory("first", Kind::EfiSystem, fixture::amount(100)),
            fixture::creation_factory("second", Kind::Data, fixture::amount(100)),
            fixture::creation_factory("third", Kind::Data, fixture::amount(100)),
            fixture::creation_factory("fourth", Kind::Data, fixture::whole()),
        ];

        let layout = layout_factory(scheme, partitions, disk, &Inventory::Absence);

        let extents = layout.map(|placed_layout| fixture::extents(&placed_layout));
        let expectation = vec![
            [2048, 204_800],
            [206_848, 204_800],
            [411_648, 204_800],
            [616_448, 1_480_704],
        ];
        assert_eq!(extents, Ok(expectation));
        Ok(())
    }

    #[test]
    fn a_fifth_partition_turns_the_fourth_slot_into_an_extension_with_logical_partitions() -> Outcome
    {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let scheme = fixture::slotted_scheme();
        let partitions = vec![
            fixture::creation_factory("first", Kind::EfiSystem, fixture::amount(100)),
            fixture::creation_factory("second", Kind::Data, fixture::amount(100)),
            fixture::creation_factory("third", Kind::Data, fixture::amount(100)),
            fixture::creation_factory("fourth", Kind::Data, fixture::amount(100)),
            fixture::creation_factory("fifth", Kind::Data, fixture::whole()),
        ];

        let layout = layout_factory(scheme, partitions, disk, &Inventory::Absence);

        let extents = layout.as_ref().map(fixture::extents);
        let positions = layout.as_ref().map(|placed_layout| {
            placed_layout
                .placements()
                .into_iter()
                .map(Placement::position)
                .collect::<Vec<usize>>()
        });
        let expectation = vec![
            [2048, 204_800],
            [206_848, 204_800],
            [411_648, 204_800],
            [616_448, 1_480_704],
            [618_496, 204_800],
            [825_344, 1_271_808],
        ];
        assert_eq!(extents, Ok(expectation));
        assert_eq!(positions, Ok(vec![1, 2, 3, 5, 6]));
        Ok(())
    }

    #[test]
    fn a_foreign_partition_keeps_its_extent_type_and_name_between_created_ones() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let scheme = fixture::unbounded_scheme();
        let partitions = vec![
            fixture::creation_factory("efi_system", Kind::EfiSystem, fixture::amount(100)),
            fixture::foreign_factory("windows", "WINDOWS-GUID"),
            fixture::creation_factory("root", Kind::Data, fixture::whole()),
        ];
        let windows = fixture::entry_factory(2, 206_848, 409_600, "windows-guid");
        let inventory = fixture::inventory_factory("unbounded", vec![windows]);

        let layout = layout_factory(scheme, partitions, disk, &inventory);

        let extents = layout.as_ref().map(fixture::extents);
        let foreign_codes = layout.as_ref().map(|placed_layout| {
            placed_layout
                .placements()
                .iter()
                .map(|placement| placement.type_code().to_string())
                .collect::<Vec<String>>()
        });
        let expectation = vec![[2048, 204_800], [206_848, 409_600], [616_448, 1_480_671]];
        assert_eq!(extents, Ok(expectation));
        let codes = vec!["efi-code", "foreign-code", "data-code"];
        assert_eq!(
            foreign_codes,
            Ok(codes.into_iter().map(str::to_owned).collect())
        );
        Ok(())
    }

    #[test]
    fn a_whole_share_before_a_foreign_partition_ends_at_it_and_a_later_one_fills_the_rest()
    -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let scheme = fixture::unbounded_scheme();
        let partitions = vec![
            fixture::creation_factory("data", Kind::Data, fixture::whole()),
            fixture::foreign_factory("windows", "windows-guid"),
            fixture::creation_factory("home", Kind::Data, fixture::whole()),
        ];
        let windows = fixture::entry_factory(2, 1_048_576, 204_800, "windows-guid");
        let inventory = fixture::inventory_factory("unbounded", vec![windows]);

        let layout = layout_factory(scheme, partitions, disk, &inventory);

        let extents = layout.map(|placed_layout| fixture::extents(&placed_layout));
        let expectation = vec![
            [2048, 1_046_528],
            [1_048_576, 204_800],
            [1_253_376, 843_743],
        ];
        assert_eq!(extents, Ok(expectation));
        Ok(())
    }

    #[test]
    fn a_foreign_partition_of_a_positional_scheme_is_looked_up_by_its_position() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let scheme = fixture::slotted_scheme();
        let partitions = vec![
            fixture::creation_factory("efi_system", Kind::EfiSystem, fixture::amount(100)),
            fixture::foreign_factory("windows", "8f3c0d2e-02"),
        ];
        let windows = fixture::entry_factory(2, 206_848, 409_600, "0badf00d-02");
        let inventory = fixture::inventory_factory("slotted", vec![windows]);

        let layout = layout_factory(scheme, partitions, disk, &inventory);

        let extents = layout.map(|placed_layout| fixture::extents(&placed_layout));
        assert_eq!(extents, Ok(vec![[2048, 204_800], [206_848, 409_600]]));
        Ok(())
    }

    #[test]
    fn a_foreign_partition_of_a_table_referenced_by_label_is_looked_up_by_its_name() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let scheme = fixture::unbounded_scheme();
        let partitions = vec![
            fixture::creation_factory("efi_system", Kind::EfiSystem, fixture::amount(100)),
            fixture::foreign_factory("foreign name", "description-guid"),
        ];
        let table = fixture::reference_table_factory(scheme, partitions, Reference::Label);
        let windows = fixture::entry_factory(2, 206_848, 409_600, "disk-guid");
        let inventory = fixture::inventory_factory("unbounded", vec![windows]);
        let parts = LayoutParts {
            table: &table,
            disk,
            inventory: &inventory,
        };

        let layout = Layout::try_from(parts);

        let identifiers = layout.map(|placed_layout| {
            placed_layout
                .placements()
                .iter()
                .map(|placement| placement.identifier().to_string())
                .collect::<Vec<String>>()
        });
        let expectation = vec!["efi_system-identifier".to_owned(), "disk-guid".to_owned()];
        assert_eq!(identifiers, Ok(expectation));
        Ok(())
    }

    #[test]
    fn a_foreign_partition_the_inventory_lacks_is_an_error() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let scheme = fixture::unbounded_scheme();
        let partitions = vec![fixture::foreign_factory("windows", "windows-guid")];
        let windows = fixture::entry_factory(1, 2048, 2048, "windows-guid");
        let inventory = fixture::inventory_factory("slotted", vec![windows]);

        let layouts = [
            layout_factory(
                scheme.clone(),
                partitions.clone(),
                disk,
                &Inventory::Absence,
            ),
            layout_factory(scheme, partitions, disk, &inventory),
        ];

        let error = Err(Error::ForeignAbsence {
            partition_name: Name::from("windows"),
            identifier: Identifier::from("windows-guid"),
        });
        assert_eq!(layouts, [error.clone(), error]);
        Ok(())
    }

    #[test]
    fn partitions_beyond_the_capacity_are_an_overflow() -> Outcome {
        let disk = fixture::disk_factory(32 * GIBIBYTE, 512)?;
        let scheme = fixture::unbounded_scheme();
        let partitions = vec![
            fixture::creation_factory("root", Kind::Data, fixture::amount(20 * 1024)),
            fixture::creation_factory("home", Kind::Data, fixture::amount(20 * 1024)),
        ];

        let layout = layout_factory(scheme, partitions, disk, &Inventory::Absence);

        let error = Err(Error::Overflow {
            need: Quantity::from(40 * GIBIBYTE),
            capacity: Quantity::from(32 * GIBIBYTE),
        });
        assert_eq!(layout, error);
        Ok(())
    }

    #[test]
    fn an_amount_beyond_its_free_span_is_an_error() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let scheme = fixture::unbounded_scheme();
        let partitions = vec![
            fixture::creation_factory("efi_system", Kind::EfiSystem, fixture::amount(300)),
            fixture::foreign_factory("windows", "windows-guid"),
        ];
        let windows = fixture::entry_factory(2, 206_848, 409_600, "windows-guid");
        let inventory = fixture::inventory_factory("unbounded", vec![windows]);

        let layout = layout_factory(scheme, partitions, disk, &inventory);

        let error = Err(Error::Space {
            partition_name: Name::from("efi_system"),
            size: Quantity::from(300 * fixture::MEBIBYTE),
            space: Quantity::from(100 * fixture::MEBIBYTE),
        });
        assert_eq!(layout, error);
        Ok(())
    }

    #[test]
    fn a_share_below_a_mebibyte_is_an_error() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let scheme = fixture::unbounded_scheme();
        let partitions = vec![
            fixture::creation_factory("data", Kind::Data, fixture::share(50, 1)),
            fixture::foreign_factory("windows", "windows-guid"),
        ];
        let windows = fixture::entry_factory(2, 4096, 2048, "windows-guid");
        let inventory = fixture::inventory_factory("unbounded", vec![windows]);

        let layout = layout_factory(scheme, partitions, disk, &inventory);

        let error = Err(Error::ShareMinimum {
            partition_name: Name::from("data"),
            share: Share::Fraction {
                scaled_percentage: 50,
                denominator: 1,
            },
            space: Quantity::from(fixture::MEBIBYTE),
        });
        assert_eq!(layout, error);
        Ok(())
    }

    #[test]
    fn a_created_partition_after_a_whole_share_is_an_error() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let scheme = fixture::unbounded_scheme();
        let partitions = vec![
            fixture::creation_factory("root", Kind::Data, fixture::whole()),
            fixture::creation_factory("home", Kind::Data, fixture::amount(1)),
        ];

        let layout = layout_factory(scheme, partitions, disk, &Inventory::Absence);

        let error = Err(Error::Exhaustion {
            partition_name: Name::from("home"),
            predecessor_name: Name::from("root"),
        });
        assert_eq!(layout, error);
        Ok(())
    }

    #[test]
    fn a_kind_the_scheme_lacks_a_type_code_for_is_an_error() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let scheme = fixture::slotted_scheme();
        let partitions = vec![fixture::creation_factory(
            "bios_boot",
            Kind::BiosBoot,
            fixture::amount(1),
        )];

        let layout = layout_factory(scheme, partitions, disk, &Inventory::Absence);

        let error = Err(Error::KindRefusal {
            partition_name: Name::from("bios_boot"),
            kind: Kind::BiosBoot,
            designation: Designation::from("slotted"),
        });
        assert_eq!(layout, error);
        Ok(())
    }

    #[test]
    fn a_partition_ending_beyond_the_limit_of_the_scheme_is_an_error() -> Outcome {
        let disk = fixture::disk_factory(3 * 1024 * GIBIBYTE, 512)?;
        let scheme = fixture::slotted_scheme();
        let partitions = vec![fixture::creation_factory(
            "root",
            Kind::Data,
            fixture::whole(),
        )];

        let layout = layout_factory(scheme, partitions, disk, &Inventory::Absence);

        let error = Err(Error::Limit {
            partition_name: Name::from("root"),
            limit: Quantity::from(2 * 1024 * GIBIBYTE),
            designation: Designation::from("slotted"),
            sector_size: disk.sector_size(),
            alternative: Designation::from("unbounded"),
        });
        assert_eq!(layout, error);
        Ok(())
    }

    #[test]
    fn a_foreign_partition_starting_before_the_end_of_its_predecessor_is_an_overlap() -> Outcome {
        let disk = fixture::disk_factory(GIBIBYTE, 512)?;
        let scheme = fixture::unbounded_scheme();
        let partitions = vec![
            fixture::foreign_factory("first", "first-guid"),
            fixture::foreign_factory("second", "second-guid"),
        ];
        let first = fixture::entry_factory(1, 616_448, 2048, "first-guid");
        let second = fixture::entry_factory(2, 206_848, 2048, "second-guid");
        let inventory = fixture::inventory_factory("unbounded", vec![first, second]);

        let layout = layout_factory(scheme, partitions, disk, &inventory);

        let partition_name = Name::from("second");
        assert_eq!(layout, Err(Error::Overlap { partition_name }));
        Ok(())
    }

    #[test]
    fn a_disk_too_small_for_its_table_is_an_error() -> Outcome {
        let disk = fixture::disk_factory(1024 * 1024, 512)?;
        let scheme = fixture::unbounded_scheme();
        let partitions = system_partitions();

        let layout = layout_factory(scheme, partitions, disk, &Inventory::Absence);

        let capacity = Quantity::from(1024 * 1024);
        assert_eq!(layout, Err(Error::Capacity { capacity }));
        Ok(())
    }
}
