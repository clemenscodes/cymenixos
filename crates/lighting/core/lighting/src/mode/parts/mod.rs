use alloc::string::String;

use crate::range::Range;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ModeParts {
    pub name: String,
    pub speed_range: Option<Range>,
    pub brightness_range: Option<Range>,
    pub color_slot_count: usize,
}
