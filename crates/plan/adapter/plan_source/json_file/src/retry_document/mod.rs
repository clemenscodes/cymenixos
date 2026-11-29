use core::time::Duration;

use plan_core_plan::retry::Retry;
use plan_core_plan::retry::RetryParts;
use serde::Deserialize;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct RetryDocument {
    interval_milliseconds: u64,
    time_bound_milliseconds: u64,
}

impl From<RetryDocument> for Retry {
    fn from(document: RetryDocument) -> Self {
        let RetryDocument {
            interval_milliseconds,
            time_bound_milliseconds,
        } = document;
        let parts = RetryParts {
            interval: Duration::from_millis(interval_milliseconds),
            time_bound: Duration::from_millis(time_bound_milliseconds),
        };
        Self::from(parts)
    }
}
