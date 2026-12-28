mod account_document;
mod boot_document;
mod entry_document;
mod error;
mod flavor_document;
mod group_document;
mod manifest_document;

use std::fs;

use serde::de::DeserializeOwned;
use transition_application::account::Account;
use transition_application::boot::record::BootRecord;
use transition_application::entry::Entry;
use transition_application::flavor::record::FlavorRecord;
use transition_application::generation::manifest::Manifest;
use transition_application::port::record_reader;

use account_document::AccountDocument;
use boot_document::BootDocument;
use entry_document::EntryDocument;

pub use error::Error;
use error::parts::ErrorParts;
use flavor_document::FlavorDocument;
use group_document::GroupDocument;
use manifest_document::ManifestDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct RecordReader;

impl From<()> for RecordReader {
    fn from((): ()) -> Self {
        Self
    }
}

const RECORD_EXTENSION: &str = ".json";

fn record_file(path: &str) -> String {
    format!("{path}{RECORD_EXTENSION}")
}

fn try_decode<T: DeserializeOwned>(path: &str) -> Result<T, Error> {
    let text = fs::read_to_string(path).map_err(|source| {
        Error::from(ErrorParts {
            path: path.to_owned(),
            description: source.to_string(),
        })
    })?;
    serde_json::from_str(&text).map_err(|source| {
        Error::from(ErrorParts {
            path: path.to_owned(),
            description: source.to_string(),
        })
    })
}

impl record_reader::RecordReader for RecordReader {
    type Error = Error;

    fn record_file(&self, path: &str) -> String {
        record_file(path)
    }

    fn try_read_entries(&self, path: &str) -> Result<Vec<Entry>, Self::Error> {
        let path = &record_file(path);
        let documents: Vec<EntryDocument> = try_decode(path)?;
        documents
            .into_iter()
            .map(|document| {
                Entry::try_from(document).map_err(|source| {
                    Error::from(ErrorParts {
                        path: path.to_owned(),
                        description: source.to_string(),
                    })
                })
            })
            .collect()
    }

    fn try_read_accounts(&self, path: &str) -> Result<Vec<Account>, Self::Error> {
        let path = &record_file(path);
        let documents: Vec<AccountDocument> = try_decode(path)?;
        Ok(documents.into_iter().map(Into::into).collect())
    }

    fn try_read_group_names(&self, path: &str) -> Result<Vec<String>, Self::Error> {
        let path = &record_file(path);
        let documents: Vec<GroupDocument> = try_decode(path)?;
        Ok(documents.into_iter().map(String::from).collect())
    }

    fn try_read_boot_record(&self, path: &str) -> Result<BootRecord, Self::Error> {
        let path = &record_file(path);
        let document: BootDocument = try_decode(path)?;
        Ok(document.into())
    }

    fn try_read_flavor_record(&self, path: &str) -> Result<FlavorRecord, Self::Error> {
        let path = &record_file(path);
        let document: FlavorDocument = try_decode(path)?;
        FlavorRecord::try_from(document).map_err(|source| {
            Error::from(ErrorParts {
                path: path.to_owned(),
                description: source.to_string(),
            })
        })
    }

    fn try_read_manifest(&self, path: &str) -> Result<Manifest, Self::Error> {
        let path = &record_file(path);
        let document: ManifestDocument = try_decode(path)?;
        Manifest::try_from(document).map_err(|source| {
            Error::from(ErrorParts {
                path: path.to_owned(),
                description: source.to_string(),
            })
        })
    }
}
