use std::io::Read as _;

use age::armor::ArmoredReader;

use crate::error::Error;
use crate::error::program_error;

const VERSION_LINE: &str = "age-encryption.org/v1";
const STANZA_PREFIX: &str = "-> ";
const MAC_PREFIX: &str = "---";
const GREASE_SUFFIX: &str = "-grease";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct HeaderStanza {
    tag: String,
    arguments: Vec<String>,
}

impl HeaderStanza {
    #[must_use]
    pub fn tag(&self) -> &str {
        &self.tag
    }

    #[must_use]
    pub fn maybe_argument(&self) -> Option<&str> {
        self.arguments.first().map(String::as_str)
    }
}

pub fn try_read_recipient_stanzas(content: &[u8]) -> Result<Vec<HeaderStanza>, Error> {
    let mut binary = Vec::new();
    ArmoredReader::new(content)
        .read_to_end(&mut binary)
        .map_err(|error| program_error(&error))?;
    let mut lines = binary.split(|byte| *byte == b'\n');
    let version = lines.next().unwrap_or_default();
    if version != VERSION_LINE.as_bytes() {
        return Err(program_error(&"no file of age of the version v1"));
    }
    let mut stanzas = Vec::new();
    for line in lines {
        if line.starts_with(MAC_PREFIX.as_bytes()) {
            return Ok(stanzas);
        }
        let Some(stanza_line) = line.strip_prefix(STANZA_PREFIX.as_bytes()) else {
            continue;
        };
        let text = String::from_utf8_lossy(stanza_line);
        let mut words = text.split(' ').map(str::to_owned);
        let tag = words.next().unwrap_or_default();
        if tag.ends_with(GREASE_SUFFIX) {
            continue;
        }
        stanzas.push(HeaderStanza {
            tag,
            arguments: words.collect(),
        });
    }
    Err(program_error(&"a header of age without its end"))
}

#[cfg(test)]
mod tests {
    use super::*;

    const ARMORED_FILE: &str = "-----BEGIN AGE ENCRYPTED FILE-----
YWdlLWVuY3J5cHRpb24ub3JnL3YxCi0+IHBpdi1wMjU2IDBvVHdZZyBBNWdheWJP
cWNiOGhNV1NlSFdxVUM4ZU5VT3JMSW1WZUFFZ1JWd2NickZ6bgp3aklUcUlHWUlV
L0hyMFVUYkxDcGRNLy93MExrVzMrdXlLS0paT1Mzc0tnCi0+IFNrd0h3LWdyZWFz
ZQpWQQotLS0gRUNhOFRjR3FoUGxoWldXeGtWbVBianBsdFdieFBWNUpqdkllWEdB
OEhxVQo0nR9FX21MKF7AA4+amgGgxa7YNtB6KW5Kx0I0dzPqzfDW6MrLnQDXinZY
lOUSkjDjktmc9Uu6YIJSMQ6f
-----END AGE ENCRYPTED FILE-----
";

    fn stanza_lines(content: &[u8]) -> Result<Vec<String>, Error> {
        let stanzas = try_read_recipient_stanzas(content)?;
        Ok(stanzas
            .iter()
            .map(|stanza| {
                let argument = stanza.maybe_argument().unwrap_or_default();
                format!("{} {argument}", stanza.tag())
            })
            .collect())
    }

    #[test]
    fn an_armored_file_of_the_plugin_names_its_card_and_no_grease() {
        let content = ARMORED_FILE.as_bytes();

        let lines = stanza_lines(content);

        assert_eq!(lines, Ok(vec!["piv-p256 0oTwYg".to_owned()]));
    }

    #[test]
    fn a_binary_file_names_every_stanza_of_its_header() {
        let content = b"age-encryption.org/v1\n-> X25519 c2hhcmU\nYm9keQ\n\
                        -> piv-p256 0oTwYg c2hhcmU\nYm9keQ\n--- bWFj\n\x00\x01";

        let lines = stanza_lines(content);

        let expectation = vec!["X25519 c2hhcmU".to_owned(), "piv-p256 0oTwYg".to_owned()];
        assert_eq!(lines, Ok(expectation));
    }

    #[test]
    fn a_file_of_sops_is_no_file_of_age() {
        let content = br#"{"data": "ENC[AES256_GCM,data:...]", "sops": {}}"#;

        let lines = stanza_lines(content);

        assert!(lines.is_err());
    }
}
