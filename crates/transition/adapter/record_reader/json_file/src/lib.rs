mod account_document;
mod boot_document;
mod error;
mod link_document;
mod manifest_document;

use std::fs;

use serde::de::DeserializeOwned;
use transition_application::boot_record::BootRecord;
use transition_application::port::record_reader;
use transition_core_account::account::Account;
use transition_core_generation::manifest::Manifest;
use transition_core_generation::manifest_entry::ManifestEntry;
use transition_core_link::link::Link;

use account_document::AccountDocument;
use boot_document::BootDocument;
pub use error::Error;
pub use link_document::LinkDocument;
use manifest_document::ManifestDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct RecordReader;

impl From<()> for RecordReader {
    fn from((): ()) -> Self {
        Self
    }
}

fn try_decode<T: DeserializeOwned>(path: &str) -> Result<T, Error> {
    let text = fs::read_to_string(path).map_err(|source| Error {
        path: path.to_owned(),
        description: source.to_string(),
    })?;
    serde_json::from_str(&text).map_err(|source| Error {
        path: path.to_owned(),
        description: source.to_string(),
    })
}

impl record_reader::RecordReader for RecordReader {
    type Error = Error;

    fn try_read_links(&self, path: &str) -> Result<Vec<Link>, Self::Error> {
        let documents: Vec<LinkDocument> = try_decode(path)?;
        Ok(documents.into_iter().map(Into::into).collect())
    }

    fn try_read_accounts(&self, path: &str) -> Result<Vec<Account>, Self::Error> {
        let documents: Vec<AccountDocument> = try_decode(path)?;
        Ok(documents.into_iter().map(Into::into).collect())
    }

    fn try_read_boot_record(&self, path: &str) -> Result<BootRecord, Self::Error> {
        let document: BootDocument = try_decode(path)?;
        Ok(document.into())
    }

    fn try_read_manifest(&self, path: &str) -> Result<Manifest, Self::Error> {
        let documents: Vec<ManifestDocument> = try_decode(path)?;
        let entries: Vec<ManifestEntry> = documents.into_iter().map(Into::into).collect();
        Ok(Manifest::from(entries))
    }
}
