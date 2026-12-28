use core::time::Duration;
use std::thread;

use lighting_application::port::pause;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct Pause;

impl From<()> for Pause {
    fn from((): ()) -> Self {
        Self
    }
}

impl pause::Pause for Pause {
    fn pause(&self, duration: Duration) {
        thread::sleep(duration);
    }
}
