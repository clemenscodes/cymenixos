mod error;

use std::process::Command;

use transition_application::port::plan_runner;

pub use error::Error;
use error::parts::ErrorParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct PlanRunner;

impl From<()> for PlanRunner {
    fn from((): ()) -> Self {
        Self
    }
}

impl plan_runner::PlanRunner for PlanRunner {
    type Error = Error;

    fn try_follow_plan(&self, path: &str) -> Result<(), Self::Error> {
        let mut command = Command::new(path);
        let status = command.status().map_err(|source| {
            Error::from(ErrorParts {
                path: path.to_owned(),
                description: source.to_string(),
            })
        })?;
        if status.success() {
            return Ok(());
        }
        let description = match status.code() {
            Some(code) => format!("exit {code}"),
            None => status.to_string(),
        };
        Err(Error::from(ErrorParts {
            path: path.to_owned(),
            description,
        }))
    }
}
