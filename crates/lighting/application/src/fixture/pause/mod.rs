use core::time::Duration;

use crate::port::pause;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct Pause;

impl pause::Pause for Pause {
    fn pause(&self, _duration: Duration) {}
}
