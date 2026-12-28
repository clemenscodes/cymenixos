use alloc::borrow::ToOwned;
use alloc::string::String;
use core::fmt;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Name {
    text: String,
}

impl From<String> for Name {
    fn from(text: String) -> Self {
        Self { text }
    }
}

impl From<&str> for Name {
    fn from(text: &str) -> Self {
        let owned_text = text.to_owned();
        Self { text: owned_text }
    }
}

impl Name {
    #[must_use]
    pub fn text(&self) -> &str {
        &self.text
    }
}

impl fmt::Display for Name {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.text)
    }
}

impl Layer for Name {
    type Layer = DomainLayer;
}

impl ValueObject for Name {}

impl domain_driven_design_application::identifier::Identifier for Name {}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::string::ToString;

    #[test]
    fn a_name_displays_its_text() {
        let text = "efi_system";

        let name = Name::from(text);

        let display = name.to_string();
        assert_eq!(display, text);
    }
}
