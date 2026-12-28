use crate::document_node::DocumentNode;
use crate::error::Error;
use crate::mac_scope::MacScope;

const UNSUPPORTED_FIELDS: [&str; 4] = [
    "encrypted_regex",
    "unencrypted_regex",
    "encrypted_comment_regex",
    "unencrypted_comment_regex",
];
const TRUE_TEXT: &str = "True";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DocumentMetadata {
    last_modification: String,
    mac: String,
    mac_scope: MacScope,
    maybe_unencrypted_suffix: Option<String>,
    maybe_encrypted_suffix: Option<String>,
}

fn metadata_error(field: &str, description: &impl ToString) -> Error {
    Error::Metadata {
        field: field.to_owned(),
        description: description.to_string(),
    }
}

fn try_read_text<'node>(metadata: &'node DocumentNode, field: &str) -> Result<&'node str, Error> {
    metadata
        .maybe_child(field)
        .and_then(DocumentNode::maybe_text)
        .ok_or_else(|| metadata_error(field, &"no text"))
}

fn maybe_suffix(metadata: &DocumentNode, field: &str) -> Option<String> {
    metadata
        .maybe_child(field)
        .and_then(DocumentNode::maybe_text)
        .filter(|suffix| !suffix.is_empty())
        .map(str::to_owned)
}

impl TryFrom<&DocumentNode> for DocumentMetadata {
    type Error = Error;

    fn try_from(metadata: &DocumentNode) -> Result<Self, Self::Error> {
        for field in UNSUPPORTED_FIELDS {
            if metadata.maybe_child(field).is_some() {
                return Err(metadata_error(
                    field,
                    &"cymenixos opens no document that names it",
                ));
            }
        }
        let last_modification = try_read_text(metadata, "lastmodified")?.to_owned();
        let mac = try_read_text(metadata, "mac")?.to_owned();
        let maybe_scope = metadata
            .maybe_child("mac_only_encrypted")
            .and_then(DocumentNode::maybe_text);
        let mac_scope = match maybe_scope {
            Some(TRUE_TEXT) => MacScope::SealedValues,
            Some(_) | None => MacScope::EveryValue,
        };
        let maybe_encrypted_suffix = maybe_suffix(metadata, "encrypted_suffix");
        let maybe_unencrypted_suffix = maybe_suffix(metadata, "unencrypted_suffix");
        Ok(Self {
            last_modification,
            mac,
            mac_scope,
            maybe_unencrypted_suffix,
            maybe_encrypted_suffix,
        })
    }
}

impl DocumentMetadata {
    #[must_use]
    pub fn last_modification(&self) -> &str {
        &self.last_modification
    }

    #[must_use]
    pub fn mac(&self) -> &str {
        &self.mac
    }

    #[must_use]
    pub fn mac_scope(&self) -> MacScope {
        self.mac_scope
    }

    #[must_use]
    pub fn maybe_unencrypted_suffix(&self) -> Option<&str> {
        self.maybe_unencrypted_suffix.as_deref()
    }

    #[must_use]
    pub fn maybe_encrypted_suffix(&self) -> Option<&str> {
        self.maybe_encrypted_suffix.as_deref()
    }
}
