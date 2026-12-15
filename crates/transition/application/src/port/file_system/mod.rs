use transition_core_entry::entry::Entry;
use transition_core_entry::presence::Presence;

pub trait FileSystem {
    type Error: core::error::Error;

    fn try_read_presence(&self, path: &str) -> Result<Presence, Self::Error>;

    fn try_place_entry(&self, entry: &Entry) -> Result<(), Self::Error>;

    fn try_place_record_link(&self, path: &str, target: &str) -> Result<(), Self::Error>;

    fn try_read_link_target(&self, path: &str) -> Result<Option<String>, Self::Error>;

    fn try_read_canonical_path(&self, path: &str) -> Result<Option<String>, Self::Error>;

    fn try_remove_entry(&self, path: &str) -> Result<(), Self::Error>;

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
}
