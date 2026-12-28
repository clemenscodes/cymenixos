mod declaration_document;
mod error;
mod table_document;

use std::fs;
use std::path::Path;
use std::path::PathBuf;

use domain_driven_design_application::adapter::Adapter;
use domain_driven_design_application::layer::InfrastructureLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::port::DrivenPort;
use domain_driven_design_application::port::Port;
use serde::de::DeserializeOwned;
use transition_application::port::storage::declaration_source;
use transition_application::storage::declaration::Declaration;
use transition_application::storage::declaration_presence::DeclarationPresence;
use transition_application::storage::table::Table;

use declaration_document::DeclarationDocument;

pub use error::Error;
use table_document::TableDocument;

const DECLARATION_FILE_NAME: &str = "storage.json";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct DeclarationSource;

impl From<()> for DeclarationSource {
    fn from((): ()) -> Self {
        Self
    }
}

impl Layer for DeclarationSource {
    type Layer = InfrastructureLayer;
}

impl Adapter for DeclarationSource {}

impl Port for DeclarationSource {}

impl DrivenPort for DeclarationSource {}

fn declaration_path(generation: &str) -> PathBuf {
    Path::new(generation).join(DECLARATION_FILE_NAME)
}

fn try_read_document<Document: DeserializeOwned>(path: &Path) -> Result<Document, Error> {
    let path_text = path.display().to_string();
    let text = fs::read_to_string(path).map_err(|source| Error::Read {
        path: path_text.clone(),
        description: source.to_string(),
    })?;
    serde_json::from_str(&text).map_err(|source| Error::Decode {
        path: path_text,
        description: source.to_string(),
    })
}

impl declaration_source::DeclarationSource for DeclarationSource {
    type Error = Error;

    fn try_read_declaration_presence(
        &self,
        generation: &str,
    ) -> Result<DeclarationPresence, Self::Error> {
        let path = declaration_path(generation);
        let existence = path.try_exists().map_err(|source| Error::Read {
            path: path.display().to_string(),
            description: source.to_string(),
        })?;
        if existence {
            Ok(DeclarationPresence::Presence)
        } else {
            Ok(DeclarationPresence::Absence)
        }
    }

    fn try_read_declaration(&self, generation: &str) -> Result<Declaration, Self::Error> {
        let path = declaration_path(generation);
        let document: DeclarationDocument = try_read_document(&path)?;
        Declaration::try_from(document)
    }

    fn try_read_table(&self, path: &str) -> Result<Table, Self::Error> {
        let table_path = Path::new(path);
        let document: TableDocument = try_read_document(table_path)?;
        Table::try_from(document)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use declaration_source::DeclarationSource as _;

    #[test]
    fn a_generation_without_a_declaration_has_none() -> Result<(), Error> {
        let declaration_source = DeclarationSource::from(());
        let process_identifier = std::process::id();
        let generation = format!("/nonexistent/cymenixos-generation-{process_identifier}");

        let presence = declaration_source.try_read_declaration_presence(&generation)?;

        assert_eq!(presence, DeclarationPresence::Absence);
        Ok(())
    }

    #[test]
    fn a_file_that_cannot_be_read_names_its_path() {
        let declaration_source = DeclarationSource::from(());
        let process_identifier = std::process::id();
        let path = format!("/nonexistent/cymenixos-table-{process_identifier}.json");

        let table = declaration_source.try_read_table(&path);

        let description = table.map_err(|error| error.to_string());
        let expectation = format!("{path}: No such file or directory (os error 2)");
        assert_eq!(description, Err(expectation));
    }
}
