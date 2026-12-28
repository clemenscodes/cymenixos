use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

use crate::Error;

const SECTOR_BYTE_COUNTS: [u64; 2] = [512, 4096];

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct SectorSize {
    byte_count: u64,
}

impl TryFrom<u64> for SectorSize {
    type Error = Error;

    fn try_from(byte_count: u64) -> Result<Self, Self::Error> {
        if SECTOR_BYTE_COUNTS.contains(&byte_count) {
            Ok(Self { byte_count })
        } else {
            Err(Error::SectorSize { byte_count })
        }
    }
}

impl SectorSize {
    #[must_use]
    pub fn byte_count(self) -> u64 {
        self.byte_count
    }
}

impl Layer for SectorSize {
    type Layer = DomainLayer;
}

impl ValueObject for SectorSize {}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::string::ToString;
    use alloc::vec;
    use alloc::vec::Vec;

    #[test]
    fn a_sector_of_512_or_4096_bytes_is_a_sector_size() {
        let byte_counts = [512, 4096];

        let sector_sizes: Vec<Result<SectorSize, Error>> =
            byte_counts.into_iter().map(SectorSize::try_from).collect();

        let expectation = vec![
            Ok(SectorSize { byte_count: 512 }),
            Ok(SectorSize { byte_count: 4096 }),
        ];
        assert_eq!(sector_sizes, expectation);
    }

    #[test]
    fn any_other_sector_size_is_an_error() {
        let byte_count = 1000;

        let sector_size = SectorSize::try_from(byte_count);

        assert_eq!(sector_size, Err(Error::SectorSize { byte_count: 1000 }));
    }

    #[test]
    fn a_sector_size_error_names_the_size() {
        let error = Error::SectorSize { byte_count: 1000 };

        let text = error.to_string();

        assert_eq!(text, "sector size 1000 bytes, neither 512 nor 4096 bytes");
    }
}
