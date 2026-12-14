use crate::database::account::DatabaseAccount;
use crate::database::group::DatabaseGroup;

pub trait AccountDatabase {
    type Error: core::error::Error;

    fn try_write_accounts(
        &self,
        accounts: &[DatabaseAccount],
        groups: &[DatabaseGroup],
    ) -> Result<(), Self::Error>;
}
