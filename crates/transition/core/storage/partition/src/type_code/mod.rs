use alloc::string::String;
use core::fmt;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct TypeCode {
    text: String,
}

impl From<&str> for TypeCode {
    fn from(text: &str) -> Self {
        let lower_text = text.to_lowercase();
        Self { text: lower_text }
    }
}

impl fmt::Display for TypeCode {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.text)
    }
}

impl Layer for TypeCode {
    type Layer = DomainLayer;
}

impl ValueObject for TypeCode {}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn two_spellings_of_a_type_code_are_equal() {
        let upper_text = "C12A7328-F81F";

        let upper_code = TypeCode::from(upper_text);

        assert_eq!(upper_code, TypeCode::from("c12a7328-f81f"));
    }
}
