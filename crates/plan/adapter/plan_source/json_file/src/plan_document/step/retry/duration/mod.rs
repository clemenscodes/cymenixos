use core::time::Duration;

use serde::Deserialize;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct DurationDocument {
    milliseconds: u64,
}

impl From<DurationDocument> for Duration {
    fn from(document: DurationDocument) -> Self {
        let DurationDocument { milliseconds } = document;
        Self::from_millis(milliseconds)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_duration_in_milliseconds_decodes_into_its_duration() {
        let text = r#"{"milliseconds": 250}"#;

        let document: Result<DurationDocument, serde_json::Error> = serde_json::from_str(text);

        let duration = document
            .map(Duration::from)
            .map_err(|error| error.to_string());
        assert_eq!(duration, Ok(Duration::from_millis(250)));
    }
}
