use core::fmt;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct TreePath {
    text: String,
}

impl Layer for TreePath {
    type Layer = DomainLayer;
}

impl ValueObject for TreePath {}

impl From<&str> for TreePath {
    fn from(text: &str) -> Self {
        let text = text.to_owned();
        Self { text }
    }
}

impl From<String> for TreePath {
    fn from(text: String) -> Self {
        Self { text }
    }
}

impl TreePath {
    #[must_use]
    pub fn text(&self) -> &str {
        &self.text
    }
}

impl fmt::Display for TreePath {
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

        let value = TreePath::from(text);

        assert_eq!(value.text(), text);
        assert_eq!(value.to_string(), text);
    }
}
