use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;
use transition_core_storage_disk::sector_size::SectorSize;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Reserve {
    Absence,
    Trailer {
        header_sector_count: u64,
        entry_byte_count: u64,
    },
}

impl Reserve {
    #[must_use]
    pub fn sector_count(self, sector_size: SectorSize) -> u64 {
        match self {
            Self::Absence => 0,
            Self::Trailer {
                header_sector_count,
                entry_byte_count,
            } => {
                let sector_byte_count = sector_size.byte_count();
                let entry_sector_count = entry_byte_count.div_ceil(sector_byte_count);
                header_sector_count.saturating_add(entry_sector_count)
            }
        }
    }
}

impl Layer for Reserve {
    type Layer = DomainLayer;
}

impl ValueObject for Reserve {}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_core_storage_disk::Error;

    #[test]
    fn a_trailer_reserves_its_header_and_its_entries_in_sectors() -> Result<(), Error> {
        let small_sector = SectorSize::try_from(512)?;
        let large_sector = SectorSize::try_from(4096)?;
        let reserve = Reserve::Trailer {
            header_sector_count: 1,
            entry_byte_count: 16384,
        };

        let small_count = reserve.sector_count(small_sector);

        let large_count = reserve.sector_count(large_sector);
        assert_eq!(small_count, 33);
        assert_eq!(large_count, 5);
        Ok(())
    }

    #[test]
    fn an_absent_reserve_reserves_nothing() -> Result<(), Error> {
        let sector_size = SectorSize::try_from(512)?;
        let reserve = Reserve::Absence;

        let sector_count = reserve.sector_count(sector_size);

        assert_eq!(sector_count, 0);
        Ok(())
    }
}
