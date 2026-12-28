use alloc::vec::Vec;
use core::time::Duration;

use crate::color::Color;
use crate::mode_settings::ModeSettings;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Action {
    ZoneResize {
        zone_index: usize,
        size: u32,
    },
    ModeUpdate {
        mode_index: usize,
        settings: ModeSettings,
    },
    ColorUpdate {
        colors: Vec<Color>,
    },
    Pause {
        duration: Duration,
    },
}
