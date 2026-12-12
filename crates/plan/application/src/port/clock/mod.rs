use core::time::Duration;

pub trait Clock {
    fn read_time(&self) -> Duration;
}
