mod error;
mod subordinate_range;

use std::fs;
use std::io::ErrorKind;
use std::io::Write;
use std::os::unix::fs::MetadataExt;
use std::os::unix::fs::OpenOptionsExt;
use std::os::unix::fs::PermissionsExt;
use std::os::unix::fs::chown;
use std::path::Path;
use std::path::PathBuf;

use transition_application::account_kind::AccountKind;
use transition_application::database::account::DatabaseAccount;
use transition_application::database::group::DatabaseGroup;
use transition_application::port::account_database;

pub use error::Error;
use error::parts::ErrorParts;
use subordinate_range::FIRST_ACCOUNT_IDENTIFIER;
use subordinate_range::SubordinateRange;

const ROOT_IDENTIFIER: u32 = 0;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct AccountDatabase {
    directory: PathBuf,
}

impl From<()> for AccountDatabase {
    fn from((): ()) -> Self {
        let directory = PathBuf::from("/etc");
        Self { directory }
    }
}

impl From<PathBuf> for AccountDatabase {
    fn from(directory: PathBuf) -> Self {
        Self { directory }
    }
}

fn path_error(path: &Path, source: &std::io::Error) -> Error {
    Error::from(ErrorParts {
        path: path.display().to_string(),
        description: source.to_string(),
    })
}

impl AccountDatabase {
    fn try_write_file(&self, name: &str, text: &str, mode: u32) -> Result<(), Error> {
        let path = self.directory.join(name);
        let temporary_path = self.directory.join(format!("{name}.cymenixos-accounts"));
        match fs::remove_file(&temporary_path) {
            Ok(()) => {}
            Err(source) if source.kind() == ErrorKind::NotFound => {}
            Err(source) => return Err(path_error(&temporary_path, &source)),
        }
        let mut file = fs::OpenOptions::new()
            .write(true)
            .create_new(true)
            .mode(mode)
            .open(&temporary_path)
            .map_err(|source| path_error(&temporary_path, &source))?;
        file.write_all(text.as_bytes())
            .and_then(|()| file.sync_all())
            .map_err(|source| path_error(&temporary_path, &source))?;
        let permissions = fs::Permissions::from_mode(mode);
        fs::set_permissions(&temporary_path, permissions)
            .map_err(|source| path_error(&temporary_path, &source))?;
        fs::rename(&temporary_path, &path).map_err(|source| path_error(&path, &source))
    }
}

fn try_create_home(account: &DatabaseAccount) -> Result<(), Error> {
    let home = Path::new(account.home());
    if let Some(parent) = home.parent() {
        fs::create_dir_all(parent).map_err(|source| path_error(parent, &source))?;
    }
    let identifier = account.identifier();
    match fs::create_dir(home) {
        Ok(()) => {}
        Err(source) if source.kind() == ErrorKind::AlreadyExists => {
            let metadata = fs::metadata(home).map_err(|source| path_error(home, &source))?;
            if metadata.uid() != ROOT_IDENTIFIER || identifier == ROOT_IDENTIFIER {
                return Ok(());
            }
        }
        Err(source) => return Err(path_error(home, &source)),
    }
    chown(home, Some(identifier), Some(identifier)).map_err(|source| path_error(home, &source))?;
    let permissions = fs::Permissions::from_mode(0o700);
    fs::set_permissions(home, permissions).map_err(|source| path_error(home, &source))
}

impl account_database::AccountDatabase for AccountDatabase {
    type Error = Error;

    fn try_write_accounts(
        &self,
        accounts: &[DatabaseAccount],
        groups: &[DatabaseGroup],
    ) -> Result<(), Self::Error> {
        let mut passwd_lines = Vec::new();
        let mut shadow_lines = Vec::new();
        let mut subordinate_lines = Vec::new();
        for account in accounts {
            let name = account.name();
            let identifier = account.identifier();
            let home = account.home();
            let shell = account.shell();
            let password = account.maybe_password_hash().unwrap_or("!");
            passwd_lines.push(format!(
                "{name}:x:{identifier}:{identifier}::{home}:{shell}\n"
            ));
            shadow_lines.push(format!("{name}:{password}:1::::::\n"));
            let login_account = account.kind() == AccountKind::Account;
            if login_account && identifier >= FIRST_ACCOUNT_IDENTIFIER {
                let range = SubordinateRange::from(identifier);
                subordinate_lines.push(format!("{name}:{range}\n"));
            }
        }
        let group_lines: Vec<String> = groups
            .iter()
            .map(|group| {
                let name = group.name();
                let identifier = group.identifier();
                let members = group.member_names().join(",");
                format!("{name}:x:{identifier}:{members}\n")
            })
            .collect();
        let passwd = passwd_lines.concat();
        let group = group_lines.concat();
        let shadow = shadow_lines.concat();
        let subordinate = subordinate_lines.concat();
        self.try_write_file("passwd", &passwd, 0o644)?;
        self.try_write_file("group", &group, 0o644)?;
        self.try_write_file("shadow", &shadow, 0o600)?;
        self.try_write_file("subuid", &subordinate, 0o644)?;
        self.try_write_file("subgid", &subordinate, 0o644)?;
        for account in accounts {
            if account.kind() == AccountKind::Account {
                try_create_home(account)?;
            }
        }
        Ok(())
    }
}
