use lighting_core_lighting::color::Color;
use lighting_core_lighting::controller::Controller;
use lighting_core_lighting::controller::parts::ControllerParts;
use lighting_core_lighting::mode_refresh::ModeRefresh;

use crate::Error;
use crate::mode_record::ModeRecord;
use crate::reader::Reader;
use crate::record_source::RecordSource;
use crate::zone_record::ZoneRecord;

const VENDOR_VERSION: u32 = 1;
const DETOUR_SERIAL_PREFIX: &str = "wireless:";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ControllerRecord {
    name: String,
    serial: String,
    active_mode: i32,
    modes: Vec<ModeRecord>,
    zones: Vec<ZoneRecord>,
    colors: Vec<Color>,
}

impl TryFrom<RecordSource<'_, '_>> for ControllerRecord {
    type Error = Error;

    fn try_from(source: RecordSource<'_, '_>) -> Result<Self, Self::Error> {
        let RecordSource { reader, version } = source;
        let _size = reader.try_u32()?;
        let _device_type = reader.try_i32()?;
        let name = reader.try_text()?;
        if version >= VENDOR_VERSION {
            reader.try_text()?;
        }
        let _description = reader.try_text()?;
        let _firmware_version = reader.try_text()?;
        let serial = reader.try_text()?;
        let _location = reader.try_text()?;
        let mode_count = reader.try_count()?;
        let active_mode = reader.try_i32()?;
        let modes = Self::try_records(reader, version, mode_count)?;
        let zone_count = reader.try_count()?;
        let zones = Self::try_records(reader, version, zone_count)?;
        let led_count = reader.try_count()?;
        for _ in 0..led_count {
            reader.try_text()?;
            reader.try_u32()?;
        }
        let colors = reader.try_colors()?;
        Ok(Self {
            name,
            serial,
            active_mode,
            modes,
            zones,
            colors,
        })
    }
}

impl ControllerRecord {
    fn try_records<R>(reader: &mut Reader<'_>, version: u32, count: usize) -> Result<Vec<R>, Error>
    where
        R: for<'reader, 'bytes> TryFrom<RecordSource<'reader, 'bytes>, Error = Error>,
    {
        (0..count)
            .map(|_| {
                let source = RecordSource {
                    reader: &mut *reader,
                    version,
                };
                R::try_from(source)
            })
            .collect()
    }

    pub fn maybe_mode(&self, mode_index: usize) -> Option<&ModeRecord> {
        self.modes.get(mode_index)
    }

    pub fn try_controller(&self, version: u32) -> Result<Controller, Error> {
        let active_mode_index =
            usize::try_from(self.active_mode).map_err(|_| Error::Magnitude {
                subject: format!("active mode {} of {}", self.active_mode, self.name),
            })?;
        let modes = self.modes.iter().map(|mode| mode.mode(version)).collect();
        let zones = self.zones.iter().map(ZoneRecord::zone).collect();
        let mode_refresh = if self.serial.starts_with(DETOUR_SERIAL_PREFIX) {
            ModeRefresh::Detour
        } else {
            ModeRefresh::Immediate
        };
        let parts = ControllerParts {
            name: self.name.clone(),
            serial: self.serial.clone(),
            modes,
            active_mode_index,
            zones,
            led_colors: self.colors.clone(),
            mode_refresh,
        };
        Ok(Controller::from(parts))
    }
}

#[cfg(test)]
mod tests {
    use lighting_core_lighting::color::parts::ColorParts;
    use lighting_core_lighting::mode::Mode;
    use lighting_core_lighting::mode::parts::ModeParts;
    use lighting_core_lighting::range::Range;
    use lighting_core_lighting::range::parts::RangeParts;
    use lighting_core_lighting::zone::Zone;
    use lighting_core_lighting::zone::parts::ZoneParts;

    use super::*;
    use crate::writer::Writer;

    fn try_encode_controller_bytes(serial: &str) -> Result<Vec<u8>, Error> {
        let mut writer = Writer::from(());
        writer.push_i32(1);
        writer.try_push_text("DRAM")?;
        writer.try_push_text("Corsair")?;
        writer.try_push_text("Memory")?;
        writer.try_push_text("1.0")?;
        writer.try_push_text(serial)?;
        writer.try_push_text("I2C: /dev/i2c-0")?;
        writer.push_u16(1);
        writer.push_i32(0);
        writer.try_push_text("Static")?;
        writer.push_i32(1);
        writer.push_u32(1 << 4);
        for value in [0, 0, 0, 255, 1, 1, 0, 200, 0, 2] {
            writer.push_u32(value);
        }
        writer.try_push_colors(&[Color::BLACK])?;
        writer.push_u16(1);
        writer.try_push_text("Stick")?;
        writer.push_i32(1);
        for value in [10, 10, 10] {
            writer.push_u32(value);
        }
        writer.push_u16(0);
        writer.push_u16(0);
        writer.push_u16(1);
        writer.try_push_text("LED 1")?;
        writer.push_u32(0);
        let white = Color::from(ColorParts {
            red: 255,
            green: 255,
            blue: 255,
        });
        writer.try_push_colors(&[white])?;
        let sized = writer.try_sized()?;
        Ok(sized.bytes().to_vec())
    }

    #[test]
    fn the_data_of_a_controller_decodes_into_its_modes_zones_and_colors() -> Result<(), Error> {
        let bytes = try_encode_controller_bytes("4A3B")?;
        let mut reader = Reader::from(&bytes[..]);
        let source = RecordSource {
            reader: &mut reader,
            version: 4,
        };

        let record = ControllerRecord::try_from(source)?;

        let controller = record.try_controller(4)?;
        let brightness_range = Range::from(RangeParts {
            minimum: 0,
            maximum: 255,
        });
        let mode = Mode::from(ModeParts {
            name: "Static".to_owned(),
            speed_range: None,
            brightness_range: Some(brightness_range),
            color_slot_count: 1,
        });
        let zone = Zone::from(ZoneParts {
            name: "Stick".to_owned(),
            size: 10,
        });
        assert_eq!(controller.name(), "DRAM");
        assert_eq!(controller.serial(), "4A3B");
        assert_eq!(controller.modes(), &[mode][..]);
        assert_eq!(controller.zones(), &[zone][..]);
        assert_eq!(controller.mode_refresh(), ModeRefresh::Immediate);
        Ok(())
    }

    #[test]
    fn a_serial_of_a_wireless_device_takes_a_detour_to_change_its_look() -> Result<(), Error> {
        let bytes = try_encode_controller_bytes("wireless:01")?;
        let mut reader = Reader::from(&bytes[..]);
        let source = RecordSource {
            reader: &mut reader,
            version: 4,
        };

        let record = ControllerRecord::try_from(source)?;

        let controller = record.try_controller(4)?;
        assert_eq!(controller.mode_refresh(), ModeRefresh::Detour);
        Ok(())
    }

    #[test]
    fn a_new_brightness_reaches_the_request_of_the_mode() -> Result<(), Error> {
        let bytes = try_encode_controller_bytes("4A3B")?;
        let mut reader = Reader::from(&bytes[..]);
        let source = RecordSource {
            reader: &mut reader,
            version: 4,
        };
        let record = ControllerRecord::try_from(source)?;
        let settings = lighting_core_lighting::mode_settings::ModeSettings::from(
            lighting_core_lighting::mode_settings::parts::ModeSettingsParts {
                brightness: Some(128),
                ..Default::default()
            },
        );

        let request = record
            .maybe_mode(0)
            .map(|mode| mode.updated(&settings).try_request(0, 4))
            .transpose()?;

        let mut expectation = Writer::from(());
        expectation.push_i32(0);
        expectation.try_push_text("Static")?;
        expectation.push_i32(1);
        expectation.push_u32(1 << 4);
        for value in [0, 0, 0, 255, 1, 1, 0, 128, 0, 2] {
            expectation.push_u32(value);
        }
        expectation.try_push_colors(&[Color::BLACK])?;
        let sized = expectation.try_sized()?;
        assert_eq!(request, Some(sized));
        Ok(())
    }
}
