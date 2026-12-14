pub mod parts;

use sha2::Digest as _;
use sha2::Sha512;

use crate::document_metadata::DocumentMetadata;
use crate::document_node::DocumentNode;
use crate::error::Error;
use crate::mac_scope::MacScope;
use crate::sealed_value::SealedValue;
use crate::sealed_value::sealed_text::SealedText;
use crate::value_encryption::ValueEncryption;
use parts::DocumentWalkParts;

pub struct DocumentWalk<'walk> {
    key: &'walk [u8],
    metadata: &'walk DocumentMetadata,
    target: Vec<String>,
    digest: Sha512,
    maybe_secret: Option<Vec<u8>>,
}

impl<'walk> From<DocumentWalkParts<'walk>> for DocumentWalk<'walk> {
    fn from(parts: DocumentWalkParts<'walk>) -> Self {
        let DocumentWalkParts {
            key,
            metadata,
            target,
        } = parts;
        Self {
            key,
            metadata,
            target,
            digest: Sha512::new(),
            maybe_secret: None,
        }
    }
}

fn additional_text(path: &[String]) -> String {
    let mut text = String::new();
    for segment in path {
        text.push_str(segment);
        text.push(':');
    }
    text
}

fn hexadecimal_text(bytes: &[u8]) -> String {
    let mut text = String::new();
    for byte in bytes {
        let pair = format!("{byte:02X}");
        text.push_str(&pair);
    }
    text
}

impl DocumentWalk<'_> {
    fn value_encryption(&self, path: &[String]) -> ValueEncryption {
        if let Some(suffix) = self.metadata.maybe_encrypted_suffix() {
            if path.iter().any(|segment| segment.ends_with(suffix)) {
                return ValueEncryption::Sealed;
            }
            return ValueEncryption::Plain;
        }
        if let Some(suffix) = self.metadata.maybe_unencrypted_suffix()
            && path.iter().any(|segment| segment.ends_with(suffix))
        {
            return ValueEncryption::Plain;
        }
        ValueEncryption::Sealed
    }

    fn try_open_leaf(&self, path: &[String], text: &str) -> Result<Vec<u8>, Error> {
        if text.is_empty() {
            return Ok(Vec::new());
        }
        let additional = additional_text(path);
        let sealed_text = SealedText {
            path: &additional,
            text,
        };
        let sealed_value = SealedValue::try_from(sealed_text)?;
        let additional_data = additional.as_bytes();
        sealed_value.try_open(&additional, self.key, additional_data)
    }

    fn try_walk_leaf(&mut self, path: &[String], text: &str) -> Result<(), Error> {
        let encryption = self.value_encryption(path);
        let plaintext = match encryption {
            ValueEncryption::Sealed => self.try_open_leaf(path, text)?,
            ValueEncryption::Plain => text.as_bytes().to_vec(),
        };
        let digested = match encryption {
            ValueEncryption::Sealed => true,
            ValueEncryption::Plain => match self.metadata.mac_scope() {
                MacScope::EveryValue => true,
                MacScope::SealedValues => false,
            },
        };
        if digested {
            self.digest.update(&plaintext);
        }
        if path == self.target.as_slice() {
            self.maybe_secret = Some(plaintext);
        }
        Ok(())
    }

    pub fn try_walk(&mut self, path: &mut Vec<String>, node: &DocumentNode) -> Result<(), Error> {
        match node {
            DocumentNode::Map { entries } => {
                for entry in entries {
                    path.push(entry.key().to_owned());
                    self.try_walk(path, entry.node())?;
                    path.pop();
                }
                Ok(())
            }
            DocumentNode::List { items } => {
                for item in items {
                    self.try_walk(path, item)?;
                }
                Ok(())
            }
            DocumentNode::Leaf { text } => self.try_walk_leaf(path, text),
        }
    }

    pub fn try_finish(self) -> Result<Vec<u8>, Error> {
        let mac_path = vec!["sops".to_owned(), "mac".to_owned()];
        let mac_text = additional_text(&mac_path);
        let sealed_text = SealedText {
            path: &mac_text,
            text: self.metadata.mac(),
        };
        let sealed_mac = SealedValue::try_from(sealed_text)?;
        let last_modification = self.metadata.last_modification().as_bytes();
        let stated_mac = sealed_mac.try_open(&mac_text, self.key, last_modification)?;
        let digest = self.digest.finalize();
        let computed_mac = hexadecimal_text(&digest);
        if stated_mac != computed_mac.as_bytes() {
            return Err(Error::Digest);
        }
        let name = self.target.join("/");
        self.maybe_secret.ok_or(Error::Absence { name })
    }
}
