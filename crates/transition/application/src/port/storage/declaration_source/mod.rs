use domain_driven_design_application::port::DrivenPort;

use crate::storage::declaration::Declaration;
use crate::storage::declaration_presence::DeclarationPresence;
use crate::storage::table::Table;

pub trait DeclarationSource: DrivenPort {
    type Error: core::error::Error;

    fn try_read_declaration_presence(
        &self,
        generation: &str,
    ) -> Result<DeclarationPresence, Self::Error>;

    fn try_read_declaration(&self, generation: &str) -> Result<Declaration, Self::Error>;

    fn try_read_table(&self, path: &str) -> Result<Table, Self::Error>;
}
