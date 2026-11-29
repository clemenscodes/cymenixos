use core::fmt;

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

impl fmt::Display for Name {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.text)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_name_displays_its_text() {
        let text = "root_mount";

        let name = Name::from(text);

        let display = name.to_string();
        assert_eq!(display, text);
    }
}
