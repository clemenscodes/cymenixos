use alloc::borrow::ToOwned;
use alloc::string::String;
use core::fmt;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Subject {
    text: String,
}

impl Layer for Subject {
    type Layer = DomainLayer;
}

impl ValueObject for Subject {}

impl From<&str> for Subject {
    fn from(text: &str) -> Self {
        let text = text.to_owned();
        Self { text }
    }
}

impl From<String> for Subject {
    fn from(text: String) -> Self {
        Self { text }
    }
}

impl Subject {
    #[must_use]
    pub fn text(&self) -> &str {
        &self.text
    }
}

impl fmt::Display for Subject {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.text)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::string::ToString;

    #[test]
    fn the_value_retains_its_text_and_shows_it() {
        let text = "sample";

        let value = Subject::from(text);

        assert_eq!(value.text(), text);
        assert_eq!(value.to_string(), text);
    }
}
