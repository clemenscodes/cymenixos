mod error;

use std::fs;
use std::io::ErrorKind;
use std::os::unix::fs::PermissionsExt;
use std::os::unix::fs::chown;
use std::path::Path;
use std::path::PathBuf;

use transition_application::port::account_database;
use transition_application::realized_account::RealizedAccount;

pub use error::Error;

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
    Error {
        path: path.display().to_string(),
        description: source.to_string(),
    }
}

impl AccountDatabase {
    fn try_write_file(&self, name: &str, text: &str, mode: u32) -> Result<(), Error> {
        let path = self.directory.join(name);
        let temporary_path = self.directory.join(format!("{name}.cymenixos-accounts"));
        fs::write(&temporary_path, text).map_err(|source| path_error(&temporary_path, &source))?;
        let permissions = fs::Permissions::from_mode(mode);
        fs::set_permissions(&temporary_path, permissions)
            .map_err(|source| path_error(&temporary_path, &source))?;
        fs::rename(&temporary_path, &path).map_err(|source| path_error(&path, &source))
    }
}

fn try_create_home(account: &RealizedAccount) -> Result<(), Error> {
    let home = Path::new(account.home());
    if let Some(parent) = home.parent() {
        fs::create_dir_all(parent).map_err(|source| path_error(parent, &source))?;
    }
    match fs::create_dir(home) {
        Ok(()) => {}
        Err(source) if source.kind() == ErrorKind::AlreadyExists => return Ok(()),
        Err(source) => return Err(path_error(home, &source)),
    }
    let identifier = account.identifier();
    chown(home, Some(identifier), Some(identifier)).map_err(|source| path_error(home, &source))?;
    let permissions = fs::Permissions::from_mode(0o700);
    fs::set_permissions(home, permissions).map_err(|source| path_error(home, &source))
}

impl account_database::AccountDatabase for AccountDatabase {
    type Error = Error;

    fn try_write_accounts(&self, accounts: &[RealizedAccount]) -> Result<(), Self::Error> {
        let mut passwd_lines = Vec::new();
        let mut group_lines = Vec::new();
        let mut shadow_lines = Vec::new();
        for account in accounts {
            let name = account.name();
            let identifier = account.identifier();
            let home = account.home();
            let shell = account.shell();
            let password = account.maybe_password_hash().unwrap_or("!");
            passwd_lines.push(format!(
                "{name}:x:{identifier}:{identifier}::{home}:{shell}\n"
            ));
            group_lines.push(format!("{name}:x:{identifier}:\n"));
            shadow_lines.push(format!("{name}:{password}:1::::::\n"));
        }
        let passwd = passwd_lines.concat();
        let group = group_lines.concat();
        let shadow = shadow_lines.concat();
        self.try_write_file("passwd", &passwd, 0o644)?;
        self.try_write_file("group", &group, 0o644)?;
        self.try_write_file("shadow", &shadow, 0o600)?;
        for account in accounts {
            try_create_home(account)?;
        }
        Ok(())
    }
}
