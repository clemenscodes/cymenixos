mod duration;

use plan_core_plan::retry::Retry;
use plan_core_plan::retry::parts::RetryParts;
use serde::Deserialize;

use duration::DurationDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct RetryDocument {
    interval: DurationDocument,
    time_bound: DurationDocument,
}

impl From<RetryDocument> for Retry {
    fn from(document: RetryDocument) -> Self {
        let RetryDocument {
            interval,
            time_bound,
        } = document;
        let parts = RetryParts {
            interval: interval.into(),
            time_bound: time_bound.into(),
        };
        Self::from(parts)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use core::time::Duration;

    #[test]
    fn a_retry_decodes_its_interval_and_its_time_bound_as_durations() {
        let text = r#"{"interval": {"milliseconds": 100}, "time_bound": {"milliseconds": 2000}}"#;

        let document: Result<RetryDocument, serde_json::Error> = serde_json::from_str(text);

        let retry = document.map(Retry::from).map_err(|error| error.to_string());
        let interval = retry.as_ref().map(Retry::interval);
        let time_bound = retry.as_ref().map(Retry::time_bound);
        assert_eq!(interval, Ok(Duration::from_millis(100)));
        assert_eq!(time_bound, Ok(Duration::from_secs(2)));
    }

    #[test]
    fn a_retry_with_its_durations_beside_each_other_is_an_error() {
        let text = r#"{"interval_milliseconds": 100, "time_bound_milliseconds": 2000}"#;

        let document: Result<RetryDocument, serde_json::Error> = serde_json::from_str(text);

        assert!(document.is_err());
    }
}
