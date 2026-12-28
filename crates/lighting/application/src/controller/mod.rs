pub mod parts;

use lighting_core_lighting::controller;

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
}

impl From<Controller> for controller::Controller {
    fn from(controller: Controller) -> Self {
        let Controller {
            name,
            serial,
            modes,
            active_mode_index,
            zones,
            led_colors,
            mode_refresh,
        } = controller;
        Self::from(controller::parts::ControllerParts {
            name,
            serial,
            modes: modes.into_iter().map(Into::into).collect(),
            active_mode_index,
            zones: zones.into_iter().map(Into::into).collect(),
            led_colors: led_colors.into_iter().map(Into::into).collect(),
            mode_refresh: mode_refresh.into(),
        })
    }
}
