use alloc::borrow::ToOwned;
use alloc::string::String;
use core::fmt;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Designation {
    text: String,
}

impl From<&str> for Designation {
    fn from(text: &str) -> Self {
        let owned_text = text.to_owned();
        Self { text: owned_text }
    }
}

impl Designation {
    #[must_use]
    pub fn text(&self) -> &str {
        &self.text
    }
}

impl fmt::Display for Designation {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.text)
    }
}

impl Layer for Designation {
    type Layer = DomainLayer;
}

impl ValueObject for Designation {}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::string::ToString;

    #[test]
    fn a_designation_displays_its_text() {
        let text = "slotted";

        let designation = Designation::from(text);

        assert_eq!(designation.to_string(), text);
    }
}
