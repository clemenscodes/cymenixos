use std::collections::BTreeMap;

use transition_core_account::account::Account;
use transition_core_account::account::parts::AccountParts;
use transition_core_account::identifier_source::IdentifierSource;
use transition_core_account::password_source::PasswordSource;
use transition_core_entry::entry::Entry;
use transition_core_generation::manifest::Manifest;

use crate::boot::record::BootRecord;
use crate::fixture;
use crate::fixture::error::FixtureError;
use crate::fixture::error::absence_error;
use crate::flavor::record::FlavorRecord;
use crate::flavor::record::parts::FlavorRecordParts;
use crate::port::record_reader::RecordReader;

const FLAVORS: [&str; 2] = ["desktop", "gaming"];

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct RecordReaderFixture {
    entries: BTreeMap<String, Vec<Entry>>,
    accounts: BTreeMap<String, Vec<Account>>,
    group_names: BTreeMap<String, Vec<String>>,
    boot_records: BTreeMap<String, BootRecord>,
    flavor_records: BTreeMap<String, FlavorRecordParts>,
    manifests: BTreeMap<String, Manifest>,
}

impl RecordReaderFixture {
    pub fn insert_entries(&mut self, path: &str, entries: Vec<Entry>) {
        let owned_path = path.to_owned();
        self.entries.insert(owned_path, entries);
    }

    pub fn insert_boot_record(&mut self, path: &str, record: BootRecord) {
        let owned_path = path.to_owned();
        self.boot_records.insert(owned_path, record);
    }

    pub fn insert_manifest(&mut self, path: &str, manifest: Manifest) {
        let owned_path = path.to_owned();
        self.manifests.insert(owned_path, manifest);
    }

    pub fn insert_flavor_record(&mut self, path: &str, parts: FlavorRecordParts) {
        let owned_path = path.to_owned();
        self.flavor_records.insert(owned_path, parts);
    }

    pub fn insert_generation(&mut self, generation: &str, kernel_digest: &str) {
        let hostname_target = format!("{generation}/hostname");
        let program_source = format!("{generation}/bin");
        let entries = vec![
            fixture::link_factory("/etc/hostname", &hostname_target),
            fixture::mirror_factory("/usr/bin", &program_source),
            fixture::directory_factory("/root"),
        ];
        let account_parts = AccountParts {
            name: "clemens".to_owned(),
            home: "/home/clemens".to_owned(),
            shell: "/bin/zsh".to_owned(),
            identifier_source: IdentifierSource::Allocation,
            password_source: PasswordSource::HashFile {
                path: "/persist/password".to_owned(),
            },
            group_names: vec!["wheel".to_owned()],
        };
        let accounts = vec![Account::from(account_parts)];
        let group_names = vec!["input".to_owned()];
        let boot_record = fixture::boot_record_factory(generation);
        let manifest = fixture::manifest_factory(kernel_digest);
        let entries_path = format!("{generation}/configuration");
        let accounts_path = format!("{generation}/accounts");
        let group_names_path = format!("{generation}/groups");
        let boot_record_path = format!("{generation}/boot");
        let manifest_path = format!("{generation}/manifest");
        self.entries.insert(entries_path, entries);
        self.accounts.insert(accounts_path, accounts);
        self.group_names.insert(group_names_path, group_names);
        self.boot_records.insert(boot_record_path, boot_record);
        self.manifests.insert(manifest_path, manifest);
    }

    pub fn insert_machine_generation(&mut self, machine_generation: &str, kernel_digest: &str) {
        let flavor_record_parts = fixture::flavor_record_parts_factory("desktop", &FLAVORS);
        let flavor_record_path = format!("{machine_generation}/flavors");
        self.insert_flavor_record(&flavor_record_path, flavor_record_parts);
        for flavor in FLAVORS {
            let flavor_generation = format!("{machine_generation}/flavors/{flavor}");
            self.insert_generation(&flavor_generation, kernel_digest);
        }
    }
}

impl RecordReader for RecordReaderFixture {
    type Error = FixtureError;

    fn record_file(&self, path: &str) -> String {
        format!("{path}.record")
    }

    fn try_read_entries(&self, path: &str) -> Result<Vec<Entry>, Self::Error> {
        self.entries
            .get(path)
            .cloned()
            .ok_or_else(|| absence_error(path))
    }

    fn try_read_accounts(&self, path: &str) -> Result<Vec<Account>, Self::Error> {
        self.accounts
            .get(path)
            .cloned()
            .ok_or_else(|| absence_error(path))
    }

    fn try_read_group_names(&self, path: &str) -> Result<Vec<String>, Self::Error> {
        self.group_names
            .get(path)
            .cloned()
            .ok_or_else(|| absence_error(path))
    }

    fn try_read_boot_record(&self, path: &str) -> Result<BootRecord, Self::Error> {
        self.boot_records
            .get(path)
            .cloned()
            .ok_or_else(|| absence_error(path))
    }

    fn try_read_flavor_record(&self, path: &str) -> Result<FlavorRecord, Self::Error> {
        let parts = self
            .flavor_records
            .get(path)
            .cloned()
            .ok_or_else(|| absence_error(path))?;
        FlavorRecord::try_from(parts).map_err(|error| {
            let description = error.to_string();
            FixtureError::from(description)
        })
    }

    fn try_read_manifest(&self, path: &str) -> Result<Manifest, Self::Error> {
        self.manifests
            .get(path)
            .cloned()
            .ok_or_else(|| absence_error(path))
    }
}
