use lighting_core_lighting::zone::Zone;
use lighting_core_lighting::zone::parts::ZoneParts;

use crate::Error;
use crate::record_source::RecordSource;

const SEGMENT_VERSION: u32 = 4;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ZoneRecord {
    name: String,
    led_count: u32,
}

impl TryFrom<RecordSource<'_, '_>> for ZoneRecord {
    type Error = Error;

    fn try_from(source: RecordSource<'_, '_>) -> Result<Self, Self::Error> {
        let RecordSource { reader, version } = source;
        let name = reader.try_text()?;
        let _zone_type = reader.try_i32()?;
        let _led_minimum = reader.try_u32()?;
        let _led_maximum = reader.try_u32()?;
        let led_count = reader.try_u32()?;
        let matrix_size = reader.try_u16()?;
        if matrix_size > 0 {
            let height = reader.try_u32()?;
            let width = reader.try_u32()?;
            let cell_count = u64::from(height) * u64::from(width);
            let length = usize::try_from(cell_count * 4).map_err(|_| Error::Magnitude {
                subject: "the matrix of a zone".to_owned(),
            })?;
            reader.try_take(length)?;
        }
        if version >= SEGMENT_VERSION {
            let segment_count = reader.try_count()?;
            for _ in 0..segment_count {
                reader.try_text()?;
                reader.try_i32()?;
                reader.try_u32()?;
                reader.try_u32()?;
            }
        }
        Ok(Self { name, led_count })
    }
}

impl ZoneRecord {
    pub fn zone(&self) -> Zone {
        Zone::from(ZoneParts {
            name: self.name.clone(),
            size: self.led_count,
        })
    }
}
