use transition_core_entry::entry::Entry;
use transition_core_entry::presence::Presence;

pub trait FileSystem {
    type Error: core::error::Error;

    fn try_read_presence(&self, path: &str) -> Result<Presence, Self::Error>;

    fn try_place_entry(&self, entry: &Entry) -> Result<(), Self::Error>;

    fn try_remove_entry(&self, path: &str) -> Result<(), Self::Error>;

    fn try_read_entry_names(&self, directory: &str) -> Result<Vec<String>, Self::Error>;

    fn try_read_text(&self, path: &str) -> Result<String, Self::Error>;

    fn try_copy_file(&self, source: &str, target: &str) -> Result<(), Self::Error>;

    fn try_write_text(&self, path: &str, text: &str) -> Result<(), Self::Error>;
}
