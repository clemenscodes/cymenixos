use alloc::string::String;
use alloc::vec::Vec;

use crate::color::Color;
use crate::mode::Mode;
use crate::mode_refresh::ModeRefresh;
use crate::zone::Zone;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ControllerParts {
    pub name: String,
    pub serial: String,
    pub modes: Vec<Mode>,
    pub active_mode_index: usize,
    pub zones: Vec<Zone>,
    pub led_colors: Vec<Color>,
    pub mode_refresh: ModeRefresh,
}
