use serde_json::Value;

use crate::error::Error;

const DOCUMENT_START: u8 = b'{';

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SealedDocument {
    files: Vec<Vec<u8>>,
}

fn document_error(description: &impl ToString) -> Error {
    Error::Document {
        description: description.to_string(),
    }
}

fn try_read_sealed_files(content: &[u8]) -> Result<Vec<Vec<u8>>, Error> {
    let document: Value =
        serde_json::from_slice(content).map_err(|error| document_error(&error))?;
    let Some(recipients) = document
        .get("sops")
        .and_then(|metadata| metadata.get("age"))
        .and_then(Value::as_array)
    else {
        return Err(document_error(&"no list sops.age"));
    };
    let mut files = Vec::new();
    for recipient in recipients {
        let Some(sealed_file) = recipient.get("enc").and_then(Value::as_str) else {
            return Err(document_error(&"an entry of sops.age without its text enc"));
        };
        files.push(sealed_file.as_bytes().to_vec());
    }
    if files.is_empty() {
        return Err(document_error(&"an empty list sops.age"));
    }
    Ok(files)
}

impl TryFrom<&[u8]> for SealedDocument {
    type Error = Error;

    fn try_from(content: &[u8]) -> Result<Self, Self::Error> {
        let maybe_first = content
            .iter()
            .copied()
            .find(|byte| !byte.is_ascii_whitespace());
        if maybe_first != Some(DOCUMENT_START) {
            let file = content.to_vec();
            return Ok(Self { files: vec![file] });
        }
        let files = try_read_sealed_files(content)?;
        Ok(Self { files })
    }
}

impl SealedDocument {
    #[must_use]
    pub fn files(&self) -> &[Vec<u8>] {
        &self.files
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_file_of_age_is_its_only_sealed_file() {
        let content =
            b"-----BEGIN AGE ENCRYPTED FILE-----\nYWdl\n-----END AGE ENCRYPTED FILE-----\n";

        let document = SealedDocument::try_from(content.as_slice());

        assert_eq!(
            document.map(|parsed| parsed.files().to_vec()),
            Ok(vec![content.to_vec()])
        );
    }

    #[test]
    fn a_document_of_sops_seals_its_key_once_for_every_recipient() {
        let content =
            br#"{"secret":"ENC[]","sops":{"age":[{"recipient":"a","enc":"first"},{"recipient":"b","enc":"second"}]}}"#;

        let document = SealedDocument::try_from(content.as_slice());

        assert_eq!(
            document.map(|parsed| parsed.files().to_vec()),
            Ok(vec![b"first".to_vec(), b"second".to_vec()])
        );
    }

    #[test]
    fn a_document_without_recipients_of_age_is_refused() {
        let content = br#"{"secret":"ENC[]","sops":{"pgp":[]}}"#;

        let document = SealedDocument::try_from(content.as_slice());

        assert_eq!(
            document,
            Err(Error::Document {
                description: "no list sops.age".to_owned()
            })
        );
    }
}
