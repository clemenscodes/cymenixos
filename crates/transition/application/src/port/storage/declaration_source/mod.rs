use domain_driven_design_core::port::DrivenPort;
use transition_core_storage_declaration::declaration::Declaration;
use transition_core_storage_table::table::Table;

use crate::storage::declaration_presence::DeclarationPresence;

pub trait DeclarationSource: DrivenPort {
    type Error: core::error::Error;

    fn try_read_declaration_presence(
        &self,
        generation: &str,
    ) -> Result<DeclarationPresence, Self::Error>;

    fn try_read_declaration(&self, generation: &str) -> Result<Declaration, Self::Error>;

    fn try_read_table(&self, path: &str) -> Result<Table, Self::Error>;
}
