use core::fmt;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Serial {
    text: String,
}

impl Layer for Serial {
    type Layer = DomainLayer;
}

impl ValueObject for Serial {}

impl From<&str> for Serial {
    fn from(text: &str) -> Self {
        let text = text.to_owned();
        Self { text }
    }
}

impl From<String> for Serial {
    fn from(text: String) -> Self {
        Self { text }
    }
}

impl Serial {
    #[must_use]
    pub fn text(&self) -> &str {
        &self.text
    }
}

impl fmt::Display for Serial {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.text)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_value_retains_its_text_and_shows_it() {
        let text = "sample";

        let value = Serial::from(text);

        assert_eq!(value.text(), text);
        assert_eq!(value.to_string(), text);
    }
}
