use core::cell::RefCell;

use crate::database::account::DatabaseAccount;
use crate::database::group::DatabaseGroup;
use crate::fixture::error::FixtureError;
use crate::port::account_database::AccountDatabase;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct AccountDatabaseFixture {
    accounts: RefCell<Vec<DatabaseAccount>>,
    groups: RefCell<Vec<DatabaseGroup>>,
}

impl AccountDatabaseFixture {
    pub fn accounts(&self) -> Vec<DatabaseAccount> {
        self.accounts.borrow().clone()
    }

    pub fn groups(&self) -> Vec<DatabaseGroup> {
        self.groups.borrow().clone()
    }
}

impl AccountDatabase for AccountDatabaseFixture {
    type Error = FixtureError;

    fn try_write_accounts(
        &self,
        accounts: &[DatabaseAccount],
        groups: &[DatabaseGroup],
    ) -> Result<(), Self::Error> {
        let stored_accounts = accounts.to_vec();
        let stored_groups = groups.to_vec();
        self.accounts.replace(stored_accounts);
        self.groups.replace(stored_groups);
        Ok(())
    }
}
