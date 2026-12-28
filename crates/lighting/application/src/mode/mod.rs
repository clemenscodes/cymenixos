pub mod parts;

use lighting_core_lighting::mode;

use crate::range::Range;
use parts::ModeParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Mode {
    name: String,
    speed_range: Option<Range>,
    brightness_range: Option<Range>,
    color_slot_count: usize,
}

impl From<ModeParts> for Mode {
    fn from(parts: ModeParts) -> Self {
        let ModeParts {
            name,
            speed_range,
            brightness_range,
            color_slot_count,
        } = parts;
        Self {
            name,
            speed_range,
            brightness_range,
            color_slot_count,
        }
    }
}

impl Mode {
    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    #[must_use]
    pub fn maybe_speed_range(&self) -> Option<&Range> {
        self.speed_range.as_ref()
    }

    #[must_use]
    pub fn maybe_brightness_range(&self) -> Option<&Range> {
        self.brightness_range.as_ref()
    }

    #[must_use]
    pub fn color_slot_count(&self) -> usize {
        self.color_slot_count
    }
}

impl From<Mode> for mode::Mode {
    fn from(mode: Mode) -> Self {
        let Mode {
            name,
            speed_range,
            brightness_range,
            color_slot_count,
        } = mode;
        Self::from(mode::parts::ModeParts {
            name,
            speed_range: speed_range.map(Into::into),
            brightness_range: brightness_range.map(Into::into),
            color_slot_count,
        })
    }
}
