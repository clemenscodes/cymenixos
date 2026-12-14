use transition_core_account::account::Account;
use transition_core_entry::entry::Entry;
use transition_core_generation::manifest::Manifest;

use crate::boot::record::BootRecord;
use crate::flavor::record::FlavorRecord;

pub trait RecordReader {
    type Error: core::error::Error;

    fn record_file(&self, path: &str) -> String;

    fn try_read_entries(&self, path: &str) -> Result<Vec<Entry>, Self::Error>;

    fn try_read_accounts(&self, path: &str) -> Result<Vec<Account>, Self::Error>;

    fn try_read_group_names(&self, path: &str) -> Result<Vec<String>, Self::Error>;

    fn try_read_boot_record(&self, path: &str) -> Result<BootRecord, Self::Error>;

    fn try_read_flavor_record(&self, path: &str) -> Result<FlavorRecord, Self::Error>;

    fn try_read_manifest(&self, path: &str) -> Result<Manifest, Self::Error>;
}
