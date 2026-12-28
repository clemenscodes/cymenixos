pub mod document_entry;
pub mod document_metadata;
pub mod document_node;
pub mod document_request;
pub mod document_walk;
pub mod error;
pub mod mac_scope;
pub mod sealed_value;
pub mod value_encryption;

use std::fs;

use transition_application::port::secret::extraction;
use transition_application::port::secret::extraction::extraction_request::ExtractionRequest;

use document_metadata::DocumentMetadata;
use document_node::DocumentNode;
use document_request::DocumentRequest;
use document_walk::DocumentWalk;
use document_walk::parts::DocumentWalkParts;
use error::Error;

const KEY_BYTES: usize = 32;
const METADATA_KEY: &str = "sops";

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct SecretExtraction;

impl From<()> for SecretExtraction {
    fn from((): ()) -> Self {
        Self
    }
}

fn file_error(path: &str, description: &impl ToString) -> Error {
    Error::File {
        path: path.to_owned(),
        description: description.to_string(),
    }
}

fn try_read_key(key_file: &str) -> Result<Vec<u8>, Error> {
    let key = fs::read(key_file).map_err(|error| file_error(key_file, &error))?;
    if key.len() != KEY_BYTES {
        let length = key.len();
        return Err(Error::Key {
            path: key_file.to_owned(),
            length,
        });
    }
    Ok(key)
}

pub fn try_open_document(request: &DocumentRequest<'_>) -> Result<Vec<u8>, Error> {
    let root: DocumentNode =
        serde_json::from_slice(request.content).map_err(|error| Error::Document {
            description: error.to_string(),
        })?;
    let DocumentNode::Map { entries } = &root else {
        return Err(Error::Document {
            description: "a document that is no map".to_owned(),
        });
    };
    let Some(metadata_node) = root.maybe_child(METADATA_KEY) else {
        return Err(Error::Document {
            description: "no metadata sops".to_owned(),
        });
    };
    let metadata = DocumentMetadata::try_from(metadata_node)?;
    let target = request.name.split('/').map(str::to_owned).collect();
    let mut walk = DocumentWalk::from(DocumentWalkParts {
        key: request.key,
        metadata: &metadata,
        target,
    });
    let mut path = Vec::new();
    for entry in entries {
        if entry.key() == METADATA_KEY {
            continue;
        }
        path.push(entry.key().to_owned());
        walk.try_walk(&mut path, entry.node())?;
        path.pop();
    }
    walk.try_finish()
}

impl extraction::SecretExtraction for SecretExtraction {
    type Error = Error;

    fn try_extract_secret(&self, request: &ExtractionRequest) -> Result<Vec<u8>, Self::Error> {
        let key = try_read_key(&request.key_file)?;
        let content =
            fs::read(&request.document).map_err(|error| file_error(&request.document, &error))?;
        let document_request = DocumentRequest {
            content: &content,
            name: &request.name,
            key: &key,
        };
        try_open_document(&document_request)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const DOCUMENT: &str = r#"{"password":"ENC[AES256_GCM,data:sZznxdmPOA==,iv:iKx07KEK+rMMjiOzfndMc6ouqKRrkqzrUPUOiOVT07c=,tag:2SvJTzUEH9vRnS7I5nqDZw==,type:str]","mail":{"token":"ENC[AES256_GCM,data:rvQf,iv:MT9WJYVlIkohAtigEhfQ9AUE9d2bSTvmev9syQhi1bg=,tag:wUmzbXMLXi7SFhycBc76BQ==,type:str]"},"names":["ENC[AES256_GCM,data:ZRqShVU=,iv:rKCy5jlN/XLKz/TeQ9zyUa4mCCk40GpAnL41jL+ePbQ=,tag:8PzDHGYqTenHj3byReR05g==,type:str]","ENC[AES256_GCM,data:u0gNFWDj,iv:KpH0U0R2iXqD7GJx2Kfvc8TcX86h8QaFpJxzA7Vq4oA=,tag:9jgsDzePIM/dtJSMaUxW3g==,type:str]"],"sops":{"lastmodified":"2026-12-13T13:56:42Z","mac":"ENC[AES256_GCM,data:+kp2nVE/5/HfWyZCS4vTggkKdkueWgTuit5lnhQzyD5xfruS1ZWYJ1UZ2twZJDM8PZ/p7vSspknw2laqT5RI927GikSu9K4+XLlGrVQAqBTF6KsLqLZXzYOy+E06LqDr6p68sxe/LVf8BGdGMEi8vfREhXbudArTgTCYjaXbVNo=,iv:oyJfgMROKNHemV8j2VhLlL9hDvOiP7PDfdFpBuQlrJg=,tag:aE9YBwUl4yIXo3dpP8WSOw==,type:str]","unencrypted_suffix":"_unencrypted","version":"3.13.3"}}"#;
    const KEY: [u8; 32] = [
        0x10, 0x14, 0xdd, 0x81, 0x3c, 0x3b, 0x30, 0x27, 0x6a, 0x10, 0x8a, 0xd1, 0xef, 0x39, 0x74,
        0x69, 0xd9, 0x4f, 0xda, 0x59, 0x29, 0x1c, 0x7e, 0x24, 0xf9, 0x3c, 0xc2, 0xce, 0xb0, 0xf0,
        0xe7, 0x0f,
    ];

    fn secret(name: &str, content: &str, key: &[u8]) -> Result<Vec<u8>, Error> {
        let request = DocumentRequest {
            content: content.as_bytes(),
            name,
            key,
        };
        try_open_document(&request)
    }

    #[test]
    fn a_nested_value_opens_with_the_key_of_the_document() {
        let name = "mail/token";

        let opened = secret(name, DOCUMENT, &KEY);

        assert_eq!(opened, Ok(b"abc".to_vec()));
    }

    #[test]
    fn a_value_at_the_root_opens_with_the_key_of_the_document() {
        let name = "password";

        let opened = secret(name, DOCUMENT, &KEY);

        assert_eq!(opened, Ok(b"hunter2".to_vec()));
    }

    #[test]
    fn another_key_opens_nothing() {
        let mut key = KEY;
        key[0] = 0;

        let opened = secret("password", DOCUMENT, &key);

        assert_eq!(
            opened,
            Err(Error::Opening {
                path: "password:".to_owned()
            })
        );
    }

    #[test]
    fn a_value_moved_to_another_key_opens_nothing() {
        let moved = DOCUMENT.replacen("\"password\"", "\"passphrase\"", 1);

        let opened = secret("passphrase", &moved, &KEY);

        assert_eq!(
            opened,
            Err(Error::Opening {
                path: "passphrase:".to_owned()
            })
        );
    }

    #[test]
    fn a_removed_value_breaks_the_digest_of_the_document() {
        let shortened = DOCUMENT.replacen(
            ",\"ENC[AES256_GCM,data:u0gNFWDj,iv:KpH0U0R2iXqD7GJx2Kfvc8TcX86h8QaFpJxzA7Vq4oA=,tag:9jgsDzePIM/dtJSMaUxW3g==,type:str]\"",
            "",
            1,
        );

        let opened = secret("password", &shortened, &KEY);

        assert_eq!(opened, Err(Error::Digest));
    }

    #[test]
    fn a_name_the_document_lacks_is_absent() {
        let name = "mail/password";

        let opened = secret(name, DOCUMENT, &KEY);

        assert_eq!(
            opened,
            Err(Error::Absence {
                name: "mail/password".to_owned()
            })
        );
    }
}
