use core::cell::RefCell;
use std::collections::BTreeMap;

use transition_core_entry::content::Content;
use transition_core_entry::entry::Entry;
use transition_core_entry::presence::Presence;

use crate::fixture::error::FixtureError;
use crate::fixture::error::absence_error;
use crate::port::file_system::FileSystem;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct FileSystemFixture {
    entries: RefCell<BTreeMap<String, Entry>>,
    entry_names: RefCell<BTreeMap<String, Vec<String>>>,
    operations: RefCell<Vec<String>>,
    texts: RefCell<BTreeMap<String, String>>,
    copies: RefCell<Vec<String>>,
    sizes: RefCell<BTreeMap<String, u64>>,
    available_byte_counts: RefCell<Vec<u64>>,
}

impl FileSystemFixture {
    pub fn insert_entry(&self, entry: Entry) {
        let path = entry.path().to_owned();
        self.entries.borrow_mut().insert(path, entry);
    }

    pub fn insert_entry_names(&self, directory: &str, names: &[&str]) {
        let owned_directory = directory.to_owned();
        let owned_names = names.iter().copied().map(str::to_owned).collect();
        self.entry_names
            .borrow_mut()
            .insert(owned_directory, owned_names);
    }

    pub fn insert_text(&self, path: &str, text: &str) {
        let owned_path = path.to_owned();
        let owned_text = text.to_owned();
        self.texts.borrow_mut().insert(owned_path, owned_text);
    }

    pub fn entries(&self) -> BTreeMap<String, Entry> {
        self.entries.borrow().clone()
    }

    pub fn operations(&self) -> Vec<String> {
        self.operations.borrow().clone()
    }

    pub fn texts(&self) -> BTreeMap<String, String> {
        self.texts.borrow().clone()
    }

    pub fn copies(&self) -> Vec<String> {
        self.copies.borrow().clone()
    }

    pub fn insert_size(&self, path: &str, byte_count: u64) {
        self.sizes.borrow_mut().insert(path.to_owned(), byte_count);
    }

    pub fn insert_available_byte_counts(&self, byte_counts: &[u64]) {
        *self.available_byte_counts.borrow_mut() = byte_counts.to_vec();
    }
}

impl FileSystem for FileSystemFixture {
    type Error = FixtureError;

    fn try_read_presence(&self, path: &str) -> Result<Presence, Self::Error> {
        let entries = self.entries.borrow();
        let texts = self.texts.borrow();
        let presence = match entries.get(path).map(Entry::content) {
            Some(Content::Link { target }) => Presence::Link {
                target: target.clone(),
            },
            Some(Content::File { .. } | Content::Directory { .. } | Content::Mirror { .. }) => {
                Presence::Entry
            }
            None if texts.contains_key(path) || self.entry_names.borrow().contains_key(path) => {
                Presence::Entry
            }
            None => Presence::Absence,
        };
        Ok(presence)
    }

    fn try_place_entry(&self, entry: &Entry) -> Result<(), Self::Error> {
        let path = entry.path();
        let placed_entry = entry.clone();
        self.insert_entry(placed_entry);
        let operation = format!("place {path}");
        self.operations.borrow_mut().push(operation);
        Ok(())
    }

    fn try_place_record_link(&self, path: &str, target: &str) -> Result<(), Self::Error> {
        let content = Content::Link {
            target: target.to_owned(),
        };
        let parts = transition_core_entry::entry::parts::EntryParts {
            path: path.to_owned(),
            content,
        };
        self.try_place_entry(&Entry::from(parts))
    }

    fn try_read_link_target(&self, path: &str) -> Result<Option<String>, Self::Error> {
        let entries = self.entries.borrow();
        let maybe_target = match entries.get(path).map(Entry::content) {
            Some(Content::Link { target }) => Some(target.clone()),
            Some(_) | None => None,
        };
        Ok(maybe_target)
    }

    fn try_read_canonical_path(&self, path: &str) -> Result<Option<String>, Self::Error> {
        Ok(Some(path.to_owned()))
    }

    fn try_remove_entry(&self, path: &str) -> Result<(), Self::Error> {
        self.entries.borrow_mut().remove(path);
        self.texts.borrow_mut().remove(path);
        for (directory, names) in self.entry_names.borrow_mut().iter_mut() {
            names.retain(|name| format!("{directory}/{name}") != path);
        }
        let operation = format!("remove {path}");
        self.operations.borrow_mut().push(operation);
        Ok(())
    }

    fn try_read_entry_names(&self, directory: &str) -> Result<Vec<String>, Self::Error> {
        self.entry_names
            .borrow()
            .get(directory)
            .cloned()
            .ok_or_else(|| absence_error(directory))
    }

    fn try_read_text(&self, path: &str) -> Result<String, Self::Error> {
        self.texts
            .borrow()
            .get(path)
            .cloned()
            .ok_or_else(|| absence_error(path))
    }

    fn try_copy_file(&self, source: &str, target: &str) -> Result<(), Self::Error> {
        let copy = format!("{source} {target}");
        self.copies.borrow_mut().push(copy);
        Ok(())
    }

    fn try_mirror_directory(
        &self,
        source: &str,
        target: &str,
        excluded_paths: &[String],
    ) -> Result<(), Self::Error> {
        let source_prefix = format!("{source}/");
        let target_prefix = format!("{target}/");
        let exclusion_presence = |relative_path: &str| {
            excluded_paths.iter().any(|excluded_path| {
                relative_path == excluded_path
                    || relative_path.starts_with(&format!("{excluded_path}/"))
            })
        };
        let mut texts = self.texts.borrow_mut();
        texts.retain(|path, _| {
            path.strip_prefix(&target_prefix)
                .is_none_or(exclusion_presence)
        });
        let source_texts: Vec<(String, String)> = texts
            .iter()
            .filter_map(|(path, text)| {
                let relative_path = path.strip_prefix(&source_prefix)?;
                if exclusion_presence(relative_path) {
                    return None;
                }
                Some((format!("{target_prefix}{relative_path}"), text.clone()))
            })
            .collect();
        texts.extend(source_texts);
        let operation = format!("mirror {source} {target}");
        self.operations.borrow_mut().push(operation);
        Ok(())
    }

    fn try_write_text(&self, path: &str, text: &str) -> Result<(), Self::Error> {
        self.insert_text(path, text);
        Ok(())
    }

    fn try_read_size(&self, path: &str) -> Result<u64, Self::Error> {
        Ok(self.sizes.borrow().get(path).copied().unwrap_or(0))
    }

    fn try_read_available_bytes(&self, _: &str) -> Result<u64, Self::Error> {
        let mut byte_counts = self.available_byte_counts.borrow_mut();
        let byte_count = match byte_counts.len() {
            0 => u64::MAX,
            1 => byte_counts[0],
            _ => byte_counts.remove(0),
        };
        Ok(byte_count)
    }
}
