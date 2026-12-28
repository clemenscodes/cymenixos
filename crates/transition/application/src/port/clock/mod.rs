use core::time::Duration;

pub trait Clock: Sync {
    fn elapsed_time(&self) -> Duration;

    fn pause(&self, duration: Duration);
}
