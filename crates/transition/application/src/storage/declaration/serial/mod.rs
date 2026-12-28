use core::fmt;

use transition_core_storage_report::serial;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Serial {
    text: String,
}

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

impl From<Serial> for serial::Serial {
    fn from(serial: Serial) -> Self {
        Self::from(serial.text)
    }
}

impl From<serial::Serial> for Serial {
    fn from(serial: serial::Serial) -> Self {
        Self::from(serial.text())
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
