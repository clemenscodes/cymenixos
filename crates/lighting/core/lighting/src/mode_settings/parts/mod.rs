use alloc::vec::Vec;

use crate::color::Color;
use crate::direction::Direction;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ModeSettingsParts {
    pub colors: Option<Vec<Color>>,
    pub speed: Option<u32>,
    pub brightness: Option<u32>,
    pub direction: Option<Direction>,
}
