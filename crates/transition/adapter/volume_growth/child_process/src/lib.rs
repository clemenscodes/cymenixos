mod error;

use std::process::Command;

use transition_application::port::volume_growth;
use transition_application::port::volume_growth::Growth;

pub use error::Error;
use error::parts::ErrorParts;

const EXHAUSTION_STATUS: i32 = 3;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct VolumeGrowth;

impl From<()> for VolumeGrowth {
    fn from((): ()) -> Self {
        Self
    }
}

fn growth_of_status(program: &str, code: Option<i32>) -> Result<Growth, Error> {
    match code {
        Some(0) => Ok(Growth::Enlargement),
        Some(EXHAUSTION_STATUS) => Ok(Growth::Exhaustion),
        Some(code) => Err(Error::from(ErrorParts {
            path: program.to_owned(),
            description: format!("exit {code}"),
        })),
        None => Err(Error::from(ErrorParts {
            path: program.to_owned(),
            description: "ended by a signal".to_owned(),
        })),
    }
}

impl volume_growth::VolumeGrowth for VolumeGrowth {
    type Error = Error;

    fn try_grow(&self, program: &str, mount_point: &str) -> Result<Growth, Self::Error> {
        let status = Command::new(program)
            .arg(mount_point)
            .status()
            .map_err(|source| {
                Error::from(ErrorParts {
                    path: program.to_owned(),
                    description: source.to_string(),
                })
            })?;
        growth_of_status(program, status.code())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn success_is_an_enlargement_and_the_status_three_an_exhaustion() {
        let enlargement = growth_of_status("/bin/growth", Some(0));
        let exhaustion = growth_of_status("/bin/growth", Some(3));

        assert_eq!(enlargement, Ok(Growth::Enlargement));
        assert_eq!(exhaustion, Ok(Growth::Exhaustion));
    }

    #[test]
    fn another_status_is_an_error_with_the_program() {
        let growth = growth_of_status("/bin/growth", Some(1));

        let expectation = Err(Error::from(ErrorParts {
            path: "/bin/growth".to_owned(),
            description: "exit 1".to_owned(),
        }));
        assert_eq!(growth, expectation);
    }
}
