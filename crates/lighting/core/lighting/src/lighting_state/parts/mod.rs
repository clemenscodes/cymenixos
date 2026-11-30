use crate::appearance::Appearance;
use crate::percentage::Percentage;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct LightingStateParts {
    pub appearance: Appearance,
    pub brightness: Percentage,
}
