use alloc::string::String;
use core::fmt;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Identifier {
    text: String,
}

impl From<&str> for Identifier {
    fn from(text: &str) -> Self {
        let lower_text = text.to_lowercase();
        Self { text: lower_text }
    }
}

impl From<String> for Identifier {
    fn from(text: String) -> Self {
        let lower_text = text.to_lowercase();
        Self { text: lower_text }
    }
}

impl fmt::Display for Identifier {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.text)
    }
}

impl Layer for Identifier {
    type Layer = DomainLayer;
}

impl ValueObject for Identifier {}

impl domain_driven_design_application::identifier::Identifier for Identifier {}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn two_spellings_of_an_identifier_are_equal() {
        let upper_text = "8F3C0D2E-1111-4A2B-9C3D-000000000001";
        let lower_text = "8f3c0d2e-1111-4a2b-9c3d-000000000001";

        let upper_identifier = Identifier::from(upper_text);

        let lower_identifier = Identifier::from(lower_text);
        assert_eq!(upper_identifier, lower_identifier);
    }
}
