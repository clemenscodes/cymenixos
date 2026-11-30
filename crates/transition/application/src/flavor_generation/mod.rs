pub mod parts;

use core::fmt;

use crate::Error;
use parts::FlavorGenerationParts;

const FLAVOR_DIRECTORY: &str = "flavors";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct FlavorGeneration {
    machine_generation: String,
    flavor: String,
}

impl From<FlavorGenerationParts> for FlavorGeneration {
    fn from(parts: FlavorGenerationParts) -> Self {
        let FlavorGenerationParts {
            machine_generation,
            flavor,
        } = parts;
        Self {
            machine_generation,
            flavor,
        }
    }
}

impl TryFrom<&str> for FlavorGeneration {
    type Error = Error;

    fn try_from(path: &str) -> Result<Self, Self::Error> {
        let mut segments = path.rsplitn(3, '/');
        let maybe_flavor = segments.next();
        let maybe_flavor_directory = segments.next();
        let maybe_machine_generation = segments.next();
        if let Some(flavor) = maybe_flavor
            && let Some(FLAVOR_DIRECTORY) = maybe_flavor_directory
            && let Some(machine_generation) = maybe_machine_generation
            && !flavor.is_empty()
            && !machine_generation.is_empty()
        {
            return Ok(Self {
                machine_generation: machine_generation.to_owned(),
                flavor: flavor.to_owned(),
            });
        }
        Err(Error::FlavorGenerationForm {
            path: path.to_owned(),
        })
    }
}

impl FlavorGeneration {
    #[must_use]
    pub fn machine_generation(&self) -> &str {
        &self.machine_generation
    }

    #[must_use]
    pub fn flavor(&self) -> &str {
        &self.flavor
    }
}

impl fmt::Display for FlavorGeneration {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let Self {
            machine_generation,
            flavor,
        } = self;
        write!(
            formatter,
            "{machine_generation}/{FLAVOR_DIRECTORY}/{flavor}"
        )
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_flavor_generation_is_the_directory_of_its_flavor_below_its_machine_generation() {
        let parts = FlavorGenerationParts {
            machine_generation: "/nix/store/a-generation".to_owned(),
            flavor: "gaming".to_owned(),
        };

        let flavor_generation = FlavorGeneration::from(parts);

        assert_eq!(
            flavor_generation.to_string(),
            "/nix/store/a-generation/flavors/gaming"
        );
    }

    #[test]
    fn a_path_below_the_flavors_of_a_machine_generation_names_both() -> Result<(), Error> {
        let path = "/nix/store/a-generation/flavors/gaming";

        let flavor_generation = FlavorGeneration::try_from(path)?;

        assert_eq!(
            flavor_generation.machine_generation(),
            "/nix/store/a-generation"
        );
        assert_eq!(flavor_generation.flavor(), "gaming");
        Ok(())
    }

    #[test]
    fn a_path_outside_the_flavors_of_a_machine_generation_is_an_error() {
        let path = "/nix/store/a-generation";

        let flavor_generation = FlavorGeneration::try_from(path);

        let expectation = Err(Error::FlavorGenerationForm {
            path: "/nix/store/a-generation".to_owned(),
        });
        assert_eq!(flavor_generation, expectation);
    }

    #[test]
    fn a_path_whose_flavor_or_machine_generation_is_empty_is_an_error() {
        let path = "/flavors/";

        let flavor_generation = FlavorGeneration::try_from(path);

        let expectation = Err(Error::FlavorGenerationForm {
            path: "/flavors/".to_owned(),
        });
        assert_eq!(flavor_generation, expectation);
    }
}
