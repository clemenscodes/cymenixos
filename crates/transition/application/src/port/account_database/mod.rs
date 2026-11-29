use crate::realized_account::RealizedAccount;

pub trait AccountDatabase {
    type Error: core::error::Error;

    fn try_write_accounts(&self, accounts: &[RealizedAccount]) -> Result<(), Self::Error>;
}
