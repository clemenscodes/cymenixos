use domain_driven_design_application::port::DrivenPort;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum CopyOwnership {
    Source,
    Account { identifier: u32, home: String },
}

pub trait TreeCopy: DrivenPort {
    type Error: core::error::Error;

    fn try_write_tree(&self, source: &str, target: &str) -> Result<(), Self::Error>;

    fn try_write_secret(&self, source: &str, target: &str) -> Result<(), Self::Error>;

    fn try_copy_tree(
        &self,
        source: &str,
        target: &str,
        ownership: &CopyOwnership,
    ) -> Result<(), Self::Error>;
}
