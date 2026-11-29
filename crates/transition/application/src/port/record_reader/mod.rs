use transition_core_account::account::Account;
use transition_core_generation::manifest::Manifest;
use transition_core_link::link::Link;

use crate::boot_record::BootRecord;

pub trait RecordReader {
    type Error: core::error::Error;

    fn try_read_links(&self, path: &str) -> Result<Vec<Link>, Self::Error>;

    fn try_read_accounts(&self, path: &str) -> Result<Vec<Account>, Self::Error>;

    fn try_read_boot_record(&self, path: &str) -> Result<BootRecord, Self::Error>;

    fn try_read_manifest(&self, path: &str) -> Result<Manifest, Self::Error>;
}
