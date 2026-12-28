use lighting_core_lighting::color::Color;
use lighting_core_lighting::direction::Direction;
use lighting_core_lighting::mode::Mode;
use lighting_core_lighting::mode::parts::ModeParts;
use lighting_core_lighting::mode_settings::ModeSettings;
use lighting_core_lighting::range::Range;
use lighting_core_lighting::range::parts::RangeParts;

use crate::Error;
use crate::record_source::RecordSource;
use crate::writer::Writer;

const SPEED_FLAG: u32 = 1;
const DIRECTION_FLAGS: u32 = 0b1110;
const BRIGHTNESS_FLAG: u32 = 1 << 4;
const BRIGHTNESS_VERSION: u32 = 3;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ModeRecord {
    name: String,
    value: i32,
    flags: u32,
    speed_minimum: u32,
    speed_maximum: u32,
    brightness_minimum: u32,
    brightness_maximum: u32,
    colors_minimum: u32,
    colors_maximum: u32,
    speed: u32,
    brightness: u32,
    direction: u32,
    color_mode: u32,
    colors: Vec<Color>,
}

impl TryFrom<RecordSource<'_, '_>> for ModeRecord {
    type Error = Error;

    fn try_from(source: RecordSource<'_, '_>) -> Result<Self, Self::Error> {
        let RecordSource { reader, version } = source;
        let brightness_presence = version >= BRIGHTNESS_VERSION;
        let name = reader.try_text()?;
        let value = reader.try_i32()?;
        let flags = reader.try_u32()?;
        let speed_minimum = reader.try_u32()?;
        let speed_maximum = reader.try_u32()?;
        let brightness_minimum = if brightness_presence {
            reader.try_u32()?
        } else {
            0
        };
        let brightness_maximum = if brightness_presence {
            reader.try_u32()?
        } else {
            0
        };
        let colors_minimum = reader.try_u32()?;
        let colors_maximum = reader.try_u32()?;
        let speed = reader.try_u32()?;
        let brightness = if brightness_presence {
            reader.try_u32()?
        } else {
            0
        };
        let direction = reader.try_u32()?;
        let color_mode = reader.try_u32()?;
        let colors = reader.try_colors()?;
        Ok(Self {
            name,
            value,
            flags,
            speed_minimum,
            speed_maximum,
            brightness_minimum,
            brightness_maximum,
            colors_minimum,
            colors_maximum,
            speed,
            brightness,
            direction,
            color_mode,
            colors,
        })
    }
}

impl ModeRecord {
    fn speed_presence(&self) -> bool {
        self.flags & SPEED_FLAG != 0
    }

    fn brightness_presence(&self, version: u32) -> bool {
        self.flags & BRIGHTNESS_FLAG != 0 && version >= BRIGHTNESS_VERSION
    }

    fn direction_presence(&self) -> bool {
        self.flags & DIRECTION_FLAGS != 0
    }

    pub fn mode(&self, version: u32) -> Mode {
        let speed_range = self.speed_presence().then(|| {
            Range::from(RangeParts {
                minimum: self.speed_minimum,
                maximum: self.speed_maximum,
            })
        });
        let brightness_range = self.brightness_presence(version).then(|| {
            Range::from(RangeParts {
                minimum: self.brightness_minimum,
                maximum: self.brightness_maximum,
            })
        });
        Mode::from(ModeParts {
            name: self.name.clone(),
            speed_range,
            brightness_range,
            color_slot_count: self.colors.len(),
        })
    }

    pub fn updated(&self, settings: &ModeSettings) -> Self {
        let mut record = self.clone();
        if let Some(colors) = settings.maybe_colors() {
            record.colors = colors.to_vec();
        }
        if let Some(speed) = settings.maybe_speed() {
            record.speed = speed;
        }
        if let Some(brightness) = settings.maybe_brightness() {
            record.brightness = brightness;
        }
        if let Some(direction) = settings.maybe_direction() {
            record.direction = match direction {
                Direction::Left => 0,
                Direction::Right => 1,
                Direction::Top => 2,
                Direction::Bottom => 3,
                Direction::HorizontalAxis => 4,
                Direction::VerticalAxis => 5,
            };
        }
        record
    }

    pub fn try_request(&self, mode_index: usize, version: u32) -> Result<Writer, Error> {
        let index = i32::try_from(mode_index).map_err(|_| Error::Magnitude {
            subject: "mode index".to_owned(),
        })?;
        let speed_presence = self.speed_presence();
        let brightness_presence = self.brightness_presence(version);
        let color_presence = !self.colors.is_empty();
        let retained = |presence: bool, value: u32| if presence { value } else { 0 };
        let mut writer = Writer::from(());
        writer.push_i32(index);
        writer.try_push_text(&self.name)?;
        writer.push_i32(self.value);
        writer.push_u32(self.flags);
        writer.push_u32(retained(speed_presence, self.speed_minimum));
        writer.push_u32(retained(speed_presence, self.speed_maximum));
        if version >= BRIGHTNESS_VERSION {
            writer.push_u32(retained(brightness_presence, self.brightness_minimum));
            writer.push_u32(retained(brightness_presence, self.brightness_maximum));
        }
        writer.push_u32(retained(color_presence, self.colors_minimum));
        writer.push_u32(retained(color_presence, self.colors_maximum));
        writer.push_u32(retained(speed_presence, self.speed));
        if version >= BRIGHTNESS_VERSION {
            writer.push_u32(retained(brightness_presence, self.brightness));
        }
        writer.push_u32(retained(self.direction_presence(), self.direction));
        writer.push_u32(self.color_mode);
        writer.try_push_colors(&self.colors)?;
        writer.try_sized()
    }
}
