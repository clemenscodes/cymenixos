use core::fmt;
use std::process::Command;

use transition_application::port::generation_comparison;

const PROGRAM_NAME: &str = "nvd";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Error {
    description: String,
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "{PROGRAM_NAME}: {}", self.description)
    }
}

impl core::error::Error for Error {}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct GenerationComparison;

impl From<()> for GenerationComparison {
    fn from((): ()) -> Self {
        Self
    }
}

fn compose_arguments(current_generation: &str, next_generation: &str) -> Vec<String> {
    let arguments = ["diff", current_generation, next_generation];
    arguments.into_iter().map(str::to_owned).collect()
}

impl generation_comparison::GenerationComparison for GenerationComparison {
    type Error = Error;

    fn try_compare_generations(
        &self,
        current_generation: &str,
        next_generation: &str,
    ) -> Result<(), Self::Error> {
        let arguments = compose_arguments(current_generation, next_generation);
        let status = Command::new(PROGRAM_NAME)
            .args(arguments)
            .status()
            .map_err(|source| Error {
                description: source.to_string(),
            })?;
        if !status.success() {
            return Err(Error {
                description: status.to_string(),
            });
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_comparison_lists_the_difference_from_the_current_to_the_next_generation() {
        let current_generation = "/nix/store/a-generation";
        let next_generation = "/nix/store/b-generation";

        let arguments = compose_arguments(current_generation, next_generation);

        assert_eq!(
            arguments,
            vec![
                "diff".to_owned(),
                current_generation.to_owned(),
                next_generation.to_owned(),
            ]
        );
    }
}
