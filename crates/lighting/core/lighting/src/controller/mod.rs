pub mod parts;

use alloc::string::String;
use alloc::vec::Vec;

use crate::color::Color;
use crate::mode::Mode;
use crate::mode_refresh::ModeRefresh;
use crate::zone::Zone;
use parts::ControllerParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Controller {
    name: String,
    serial: String,
    modes: Vec<Mode>,
    active_mode_index: usize,
    zones: Vec<Zone>,
    led_colors: Vec<Color>,
    mode_refresh: ModeRefresh,
}

impl From<ControllerParts> for Controller {
    fn from(parts: ControllerParts) -> Self {
        let ControllerParts {
            name,
            serial,
            modes,
            active_mode_index,
            zones,
            led_colors,
            mode_refresh,
        } = parts;
        Self {
            name,
            serial,
            modes,
            active_mode_index,
            zones,
            led_colors,
            mode_refresh,
        }
    }
}

impl Controller {
    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    #[must_use]
    pub fn serial(&self) -> &str {
        &self.serial
    }

    #[must_use]
    pub fn modes(&self) -> &[Mode] {
        &self.modes
    }

    #[must_use]
    pub fn zones(&self) -> &[Zone] {
        &self.zones
    }

    #[must_use]
    pub fn led_colors(&self) -> &[Color] {
        &self.led_colors
    }

    #[must_use]
    pub fn mode_refresh(&self) -> ModeRefresh {
        self.mode_refresh
    }

    #[must_use]
    pub fn maybe_active_mode(&self) -> Option<&Mode> {
        self.modes.get(self.active_mode_index)
    }

    #[must_use]
    pub fn maybe_mode_index(&self, name: &str) -> Option<usize> {
        self.modes
            .iter()
            .position(|mode| mode.name().eq_ignore_ascii_case(name))
    }

    #[must_use]
    pub fn maybe_mode(&self, name: &str) -> Option<&Mode> {
        let index = self.maybe_mode_index(name)?;
        self.modes.get(index)
    }

    #[must_use]
    pub fn maybe_detour_mode_index(&self, name: &str) -> Option<usize> {
        self.modes
            .iter()
            .position(|mode| !mode.name().eq_ignore_ascii_case(name))
    }
}
