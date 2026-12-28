pub mod copy_currency;
pub mod entry_owner;
pub mod package_file;

use std::io::Read;

use transition_core_entry::entry::Entry;
use transition_core_entry::operation::Operation;
use transition_core_entry::presence::Presence;
use transition_core_package::source::node::SourceNode;

use crate::port::file_system::copy_currency::CopyCurrency;
use crate::port::file_system::entry_owner::EntryOwner;
use crate::port::file_system::package_file::PackageFile;

pub trait FileSystem {
    type Error: core::error::Error;

    fn try_read_presence(&self, path: &str) -> Result<Presence, Self::Error>;

    fn try_write_entry(&self, entry: &Entry) -> Result<(), Self::Error>;

    fn try_read_canonical_path(&self, path: &str) -> Result<Option<String>, Self::Error>;

    fn try_remove_entry(&self, path: &str) -> Result<(), Self::Error>;

    fn try_create_hard_link(&self, target: &str, path: &str) -> Result<bool, Self::Error>;

    fn try_conduct_owned_operations(
        &self,
        owner: &EntryOwner,
        operations: &[Operation],
    ) -> Result<(), Self::Error>;

    fn try_read_entry_names(&self, directory: &str) -> Result<Vec<String>, Self::Error>;

    fn try_read_text(&self, path: &str) -> Result<String, Self::Error>;

    fn try_copy_file(&self, source: &str, target: &str) -> Result<(), Self::Error>;

    fn try_mirror_directory(
        &self,
        source: &str,
        target: &str,
        excluded_paths: &[String],
    ) -> Result<(), Self::Error>;

    fn try_write_text(&self, path: &str, text: &str) -> Result<(), Self::Error>;

    fn try_read_size(&self, path: &str) -> Result<u64, Self::Error>;

    fn try_read_available_bytes(&self, path: &str) -> Result<u64, Self::Error>;

    fn try_read_source_nodes(&self, path: &str) -> Result<Vec<SourceNode>, Self::Error>;

    fn try_open_source(&self, path: &str) -> Result<Box<dyn Read + '_>, Self::Error>;

    fn try_read_copy_currency(&self, source: &str, path: &str)
    -> Result<CopyCurrency, Self::Error>;

    fn try_write_package_file(&self, package_file: &PackageFile) -> Result<(), Self::Error>;
}
