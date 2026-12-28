use core::time::Duration;

use crate::Error;
use crate::error::storage_error;
use crate::port::clock::Clock;
use crate::port::storage::disk_finder::search_outcome::SearchOutcome;
use crate::storage::declaration::device_path::DevicePath;

const FINDER_NAME: &str = "disk finder";
const SEARCH_PAUSE: Duration = Duration::from_millis(250);
const SEARCH_PAUSES: u32 = 60;

pub fn try_await_device<SearchError: core::error::Error>(
    clock: &impl Clock,
    try_search: &dyn Fn() -> Result<SearchOutcome, SearchError>,
) -> Result<DevicePath, Error> {
    let mut pauses = 0;
    loop {
        match try_search().map_err(|error| storage_error(FINDER_NAME, &error))? {
            SearchOutcome::Device(device) => return Ok(device),
            SearchOutcome::Absence { description } if pauses == SEARCH_PAUSES => {
                let seconds = (SEARCH_PAUSE * SEARCH_PAUSES).as_secs();
                let report = format!("{description} ({seconds}s)");
                return Err(storage_error(FINDER_NAME, &report));
            }
            SearchOutcome::Absence { .. } => {}
        }
        pauses += 1;
        clock.pause(SEARCH_PAUSE);
    }
}

#[cfg(test)]
mod tests {
    use core::cell::Cell;

    use super::*;
    use crate::fixture::clock::ClockFixture;
    use crate::fixture::error::FixtureError;

    fn search_outcome(count: u32, absences: u32) -> SearchOutcome {
        if count > absences {
            return SearchOutcome::Device(DevicePath::from("/dev/sda"));
        }
        SearchOutcome::Absence {
            description: "serial A: no disk".to_owned(),
        }
    }

    #[test]
    fn a_device_that_appears_later_is_found() {
        let clock = ClockFixture::default();
        let count = Cell::new(0);

        let device = try_await_device(&clock, &|| -> Result<SearchOutcome, FixtureError> {
            count.set(count.get() + 1);
            Ok(search_outcome(count.get(), 60))
        });

        assert_eq!(device, Ok(DevicePath::from("/dev/sda")));
        assert_eq!(clock.elapsed_time(), Duration::from_secs(15));
    }

    #[test]
    fn a_device_that_never_appears_is_searched_for_fifteen_seconds() {
        let clock = ClockFixture::default();
        let count = Cell::new(0);

        let device = try_await_device(&clock, &|| -> Result<SearchOutcome, FixtureError> {
            count.set(count.get() + 1);
            Ok(search_outcome(count.get(), u32::MAX))
        });

        let report = "serial A: no disk (15s)";
        assert_eq!(device, Err(storage_error(FINDER_NAME, &report)));
        assert_eq!(count.get(), 61);
        assert_eq!(clock.elapsed_time(), Duration::from_secs(15));
    }

    #[test]
    fn an_error_of_the_search_ends_it_at_once() {
        let clock = ClockFixture::default();

        let device = try_await_device(&clock, &|| Err(FixtureError::from("refused".to_owned())));

        assert!(device.is_err());
        assert_eq!(clock.elapsed_time(), Duration::ZERO);
    }
}
