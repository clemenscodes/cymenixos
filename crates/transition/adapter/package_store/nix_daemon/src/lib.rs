mod error;

use std::fs;
use std::process::Command;

use transition_application::port::package_store;

pub use error::Error;
use error::parts::ErrorParts;

const PROGRAM_NAME: &str = "nix-store";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct PackageStore;

impl From<()> for PackageStore {
    fn from((): ()) -> Self {
        Self
    }
}

fn compose_arguments(store_path: &str, root: &str) -> Vec<String> {
    let arguments = ["--realise", store_path, "--add-root", root];
    arguments.into_iter().map(str::to_owned).collect()
}

impl package_store::PackageStore for PackageStore {
    type Error = Error;

    fn try_realise_generation(&self, store_path: &str, root: &str) -> Result<String, Self::Error> {
        let arguments = compose_arguments(store_path, root);
        let mut command = Command::new(PROGRAM_NAME);
        command.args(arguments);
        command.env("NIX_REMOTE", "daemon");
        let output = command.output().map_err(|source| {
            Error::from(ErrorParts {
                path: store_path.to_owned(),
                description: source.to_string(),
            })
        })?;
        if !output.status.success() {
            let error_output = String::from_utf8_lossy(&output.stderr);
            let error_text = error_output.trim_end();
            let status = output.status;
            let status_text = match status.code() {
                Some(code) => format!("exit {code}"),
                None => status.to_string(),
            };
            let description = format!("{PROGRAM_NAME} failed ({status_text}): {error_text}");
            return Err(Error::from(ErrorParts {
                path: store_path.to_owned(),
                description,
            }));
        }
        let target = fs::read_link(root).map_err(|source| {
            Error::from(ErrorParts {
                path: root.to_owned(),
                description: source.to_string(),
            })
        })?;
        let generation = target.display().to_string();
        Ok(generation)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_build_realises_the_store_path_and_roots_it_at_the_link() {
        let store_path = "/nix/store/c-home-alice.drv";
        let root = "/home/alice/.local/state/cymenixos/homes/home-1-link";

        let arguments = compose_arguments(store_path, root);

        assert_eq!(
            arguments,
            vec![
                "--realise".to_owned(),
                store_path.to_owned(),
                "--add-root".to_owned(),
                root.to_owned(),
            ]
        );
    }
}
