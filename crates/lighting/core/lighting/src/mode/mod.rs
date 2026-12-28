pub mod parts;

use alloc::string::String;
use alloc::vec;

use crate::Error;
use crate::color::Color;
use crate::look::Look;
use crate::mode_settings::ModeSettings;
use crate::mode_settings::parts::ModeSettingsParts;
use crate::percentage::Percentage;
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
        self.speed_range
            .as_ref()
            .filter(|range| range.minimum() != range.maximum())
    }

    #[must_use]
    pub fn maybe_brightness_range(&self) -> Option<&Range> {
        self.brightness_range
            .as_ref()
            .filter(|range| range.minimum() != range.maximum())
    }

    #[must_use]
    pub fn color_slot_count(&self) -> usize {
        self.color_slot_count
    }

    pub fn try_illumination_settings(
        &self,
        look: &Look,
        brightness: Percentage,
    ) -> Result<ModeSettings, Error> {
        let look_colors = look.colors();
        let colors = if look_colors.is_empty() || self.color_slot_count == 0 {
            None
        } else {
            let slot_color = |slot: usize| look_colors[slot % look_colors.len()];
            Some((0..self.color_slot_count).map(slot_color).collect())
        };
        let speed = look.maybe_speed().and_then(|percentage| {
            let range = self.maybe_speed_range()?;
            Some(range.value(percentage))
        });
        let brightness = match self.maybe_brightness_range() {
            Some(range) => {
                let base = look.maybe_brightness().unwrap_or(Percentage::FULL);
                let share = base.try_share(brightness)?;
                Some(range.value(share))
            }
            None => None,
        };
        let parts = ModeSettingsParts {
            colors,
            speed,
            brightness,
            direction: look.maybe_direction(),
        };
        Ok(ModeSettings::from(parts))
    }

    #[must_use]
    pub fn darkness_settings(&self) -> ModeSettings {
        let colors = if self.color_slot_count == 0 {
            None
        } else {
            Some(vec![Color::BLACK; self.color_slot_count])
        };
        let parts = ModeSettingsParts {
            colors,
            ..ModeSettingsParts::default()
        };
        ModeSettings::from(parts)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::direction::Direction;
    use crate::look::parts::LookParts;
    use crate::range::parts::RangeParts;
    use alloc::borrow::ToOwned;

    fn wave_mode() -> Mode {
        let speed_range = Range::from(RangeParts {
            minimum: 0,
            maximum: 200,
        });
        let brightness_range = Range::from(RangeParts {
            minimum: 0,
            maximum: 100,
        });
        Mode::from(ModeParts {
            name: "Rainbow Wave".to_owned(),
            speed_range: Some(speed_range),
            brightness_range: Some(brightness_range),
            color_slot_count: 3,
        })
    }

    fn try_create_wave_look() -> Result<Look, Error> {
        let red = Color::try_from("FF0000")?;
        let blue = Color::try_from("0000FF")?;
        let half = Percentage::try_from(50)?;
        Ok(Look::from(LookParts {
            effect: "Rainbow Wave".to_owned(),
            colors: vec![red, blue],
            speed: Some(half),
            brightness: Some(half),
            direction: Some(Direction::Left),
        }))
    }

    #[test]
    fn a_look_fills_every_color_slot_and_scales_speed_and_brightness() -> Result<(), Error> {
        let mode = wave_mode();
        let look = try_create_wave_look()?;
        let lighting_brightness = Percentage::try_from(50)?;

        let settings = mode.try_illumination_settings(&look, lighting_brightness)?;

        let red = Color::try_from("FF0000")?;
        let blue = Color::try_from("0000FF")?;
        let expectation = ModeSettings::from(ModeSettingsParts {
            colors: Some(vec![red, blue, red]),
            speed: Some(100),
            brightness: Some(25),
            direction: Some(Direction::Left),
        });
        assert_eq!(settings, expectation);
        Ok(())
    }

    #[test]
    fn a_mode_without_a_range_retains_its_speed_and_its_brightness() -> Result<(), Error> {
        let mode = Mode::from(ModeParts {
            name: "Static".to_owned(),
            ..ModeParts::default()
        });
        let look = try_create_wave_look()?;

        let settings = mode.try_illumination_settings(&look, Percentage::FULL)?;

        let expectation = ModeSettings::from(ModeSettingsParts {
            direction: Some(Direction::Left),
            ..ModeSettingsParts::default()
        });
        assert_eq!(settings, expectation);
        Ok(())
    }

    #[test]
    fn darkness_turns_every_color_slot_black() {
        let mode = wave_mode();

        let settings = mode.darkness_settings();

        let expectation = Some(&[Color::BLACK; 3][..]);
        assert_eq!(settings.maybe_colors(), expectation);
    }
}
