use alloc::string::String;
use alloc::vec::Vec;

use crate::color::Color;
use crate::direction::Direction;
use crate::percentage::Percentage;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct LookParts {
    pub effect: String,
    pub colors: Vec<Color>,
    pub speed: Option<Percentage>,
    pub brightness: Option<Percentage>,
    pub direction: Option<Direction>,
}
