use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

pub mod parts;

use transition_core_storage_disk::sector_size::SectorSize;

use crate::Error;
use parts::AreaParts;

const ALIGNMENT_BYTE_COUNT: u64 = 1024 * 1024;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Area {
    first: u64,
    last: u64,
    alignment: u64,
    sector_size: SectorSize,
}

impl TryFrom<AreaParts<'_>> for Area {
    type Error = Error;

    fn try_from(parts: AreaParts<'_>) -> Result<Self, Self::Error> {
        let AreaParts { scheme, disk } = parts;
        let sector_size = disk.sector_size();
        let sector_byte_count = sector_size.byte_count();
        let alignment = ALIGNMENT_BYTE_COUNT / sector_byte_count;
        let reserve_count = scheme.reserve().sector_count(sector_size);
        let capacity = disk.capacity();
        let last = disk
            .sector_count()
            .checked_sub(1)
            .and_then(|final_sector| final_sector.checked_sub(reserve_count))
            .filter(|last_usable| *last_usable >= alignment)
            .ok_or(Error::Capacity { capacity })?;
        Ok(Self {
            first: alignment,
            last,
            alignment,
            sector_size,
        })
    }
}

impl Area {
    #[must_use]
    pub fn first(self) -> u64 {
        self.first
    }

    #[must_use]
    pub fn last(self) -> u64 {
        self.last
    }

    #[must_use]
    pub fn end(self) -> u64 {
        self.last.saturating_add(1)
    }

    #[must_use]
    pub fn sector_size(self) -> SectorSize {
        self.sector_size
    }

    #[must_use]
    pub fn alignment_byte_count(self) -> u64 {
        ALIGNMENT_BYTE_COUNT
    }

    #[must_use]
    pub fn aligned(self, sector: u64) -> u64 {
        let alignment = self.alignment;
        sector.div_ceil(alignment).saturating_mul(alignment)
    }

    #[must_use]
    pub fn byte_count(self, sector_count: u64) -> u64 {
        let sector_byte_count = self.sector_size.byte_count();
        sector_count.saturating_mul(sector_byte_count)
    }
}

impl Layer for Area {
    type Layer = DomainLayer;
}

impl ValueObject for Area {}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_core_storage_size::quantity::Quantity;

    use crate::fixture;

    #[test]
    fn a_table_with_a_trailer_ends_before_its_reserve()
    -> Result<(), transition_core_storage_disk::Error> {
        let scheme = fixture::unbounded_scheme();
        let disk = fixture::disk_factory(4 * 1024 * 1024 * 1024, 512)?;
        let parts = AreaParts {
            scheme: &scheme,
            disk,
        };

        let area = Area::try_from(parts);

        let last = area.map(Area::last);
        assert_eq!(last, Ok(8_388_608 - 34));
        Ok(())
    }

    #[test]
    fn a_table_without_a_reserve_reaches_the_final_sector()
    -> Result<(), transition_core_storage_disk::Error> {
        let scheme = fixture::slotted_scheme();
        let disk = fixture::disk_factory(1024 * 1024 * 1024, 4096)?;
        let parts = AreaParts {
            scheme: &scheme,
            disk,
        };

        let area = Area::try_from(parts);

        let bounds = area.map(|usable_area| [usable_area.first(), usable_area.last()]);
        assert_eq!(bounds, Ok([256, 262_143]));
        Ok(())
    }

    #[test]
    fn a_disk_without_room_after_the_first_mebibyte_is_an_error()
    -> Result<(), transition_core_storage_disk::Error> {
        let scheme = fixture::unbounded_scheme();
        let disk = fixture::disk_factory(512 * 1024, 512)?;
        let parts = AreaParts {
            scheme: &scheme,
            disk,
        };

        let area = Area::try_from(parts);

        let capacity = Quantity::from(512 * 1024);
        assert_eq!(area, Err(Error::Capacity { capacity }));
        Ok(())
    }

    #[test]
    fn a_sector_is_aligned_up_to_the_next_mebibyte()
    -> Result<(), transition_core_storage_disk::Error> {
        let scheme = fixture::unbounded_scheme();
        let disk = fixture::disk_factory(1024 * 1024 * 1024, 512)?;
        let parts = AreaParts {
            scheme: &scheme,
            disk,
        };

        let area = Area::try_from(parts);

        let starts = area.map(|usable_area| [usable_area.aligned(2048), usable_area.aligned(2049)]);
        assert_eq!(starts, Ok([2048, 4096]));
        Ok(())
    }
}
