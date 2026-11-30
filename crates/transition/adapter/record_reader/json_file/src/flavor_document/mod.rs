use serde::Deserialize;
use transition_application::Error;
use transition_application::flavor_record::FlavorRecord;
use transition_application::flavor_record::parts::FlavorRecordParts;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct FlavorDocument {
    default_flavor: String,
    flavors: Vec<String>,
}

impl TryFrom<FlavorDocument> for FlavorRecord {
    type Error = Error;

    fn try_from(document: FlavorDocument) -> Result<Self, Self::Error> {
        let FlavorDocument {
            default_flavor,
            flavors,
        } = document;
        let parts = FlavorRecordParts {
            default_flavor,
            flavors,
        };
        Self::try_from(parts)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn try_decode_record(text: &str) -> Result<FlavorRecord, String> {
        let document: FlavorDocument =
            serde_json::from_str(text).map_err(|error| error.to_string())?;
        FlavorRecord::try_from(document).map_err(|error| error.to_string())
    }

    #[test]
    fn a_document_becomes_the_record_of_its_flavors() {
        let text = r#"{"default_flavor": "desktop", "flavors": ["desktop", "gaming"]}"#;

        let record = try_decode_record(text);

        let menu_flavors = record.as_ref().map(FlavorRecord::menu_flavors);
        let default_flavor = record.as_ref().map(FlavorRecord::default_flavor);
        assert_eq!(menu_flavors, Ok(vec!["desktop", "gaming"]));
        assert_eq!(default_flavor, Ok("desktop"));
    }

    #[test]
    fn a_default_flavor_that_is_none_of_the_flavors_is_an_error() {
        let text = r#"{"default_flavor": "server", "flavors": ["desktop", "gaming"]}"#;

        let record = try_decode_record(text);

        let expectation =
            Err("the default flavor server is none of the flavors desktop, gaming".to_owned());
        assert_eq!(record, expectation);
    }

    #[test]
    fn a_field_the_format_does_not_know_is_an_error() {
        let text = r#"{"default_flavor": "desktop", "flavors": ["desktop"], "kernel": "linux"}"#;

        let record = try_decode_record(text);

        assert!(record.is_err());
    }
}
