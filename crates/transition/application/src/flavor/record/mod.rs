pub mod parts;

use crate::Error;
use parts::FlavorRecordParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct FlavorRecord {
    default_flavor: String,
    flavors: Vec<String>,
}

impl TryFrom<FlavorRecordParts> for FlavorRecord {
    type Error = Error;

    fn try_from(parts: FlavorRecordParts) -> Result<Self, Self::Error> {
        let FlavorRecordParts {
            default_flavor,
            flavors,
        } = parts;
        if !flavors.contains(&default_flavor) {
            return Err(Error::DefaultFlavorAbsence {
                default_flavor,
                flavors,
            });
        }
        Ok(Self {
            default_flavor,
            flavors,
        })
    }
}

impl FlavorRecord {
    #[must_use]
    pub fn default_flavor(&self) -> &str {
        &self.default_flavor
    }

    #[must_use]
    pub fn menu_flavors(&self) -> Vec<&str> {
        let default_flavor = self.default_flavor.as_str();
        let remaining_flavors = self
            .flavors
            .iter()
            .map(String::as_str)
            .filter(|flavor| *flavor != default_flavor);
        core::iter::once(default_flavor)
            .chain(remaining_flavors)
            .collect()
    }

    #[must_use]
    pub fn select_flavor(&self, current_flavor: &str) -> &str {
        let maybe_current_flavor = self
            .flavors
            .iter()
            .find(|flavor| flavor.as_str() == current_flavor);
        maybe_current_flavor.unwrap_or(&self.default_flavor)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    use crate::fixture;

    #[test]
    fn the_menu_offers_the_default_flavor_first_and_the_remaining_flavors_in_the_order_of_the_list()
    -> Result<(), Error> {
        let parts =
            fixture::flavor_record_parts_factory("gaming", &["desktop", "gaming", "server"]);

        let record = FlavorRecord::try_from(parts)?;

        assert_eq!(record.menu_flavors(), vec!["gaming", "desktop", "server"]);
        Ok(())
    }

    #[test]
    fn a_default_flavor_that_is_none_of_the_flavors_is_an_error() {
        let parts = fixture::flavor_record_parts_factory("server", &["desktop", "gaming"]);

        let record = FlavorRecord::try_from(parts);

        let expectation = Err(Error::DefaultFlavorAbsence {
            default_flavor: "server".to_owned(),
            flavors: vec!["desktop".to_owned(), "gaming".to_owned()],
        });
        assert_eq!(record, expectation);
    }

    #[test]
    fn a_switch_retains_the_current_flavor_where_the_record_has_it() -> Result<(), Error> {
        let parts = fixture::flavor_record_parts_factory("desktop", &["desktop", "gaming"]);
        let record = FlavorRecord::try_from(parts)?;

        let flavor = record.select_flavor("gaming");

        assert_eq!(flavor, "gaming");
        Ok(())
    }

    #[test]
    fn a_switch_takes_the_default_flavor_where_the_record_lacks_the_current_one()
    -> Result<(), Error> {
        let parts = fixture::flavor_record_parts_factory("desktop", &["desktop", "gaming"]);
        let record = FlavorRecord::try_from(parts)?;

        let flavor = record.select_flavor("server");

        assert_eq!(flavor, "desktop");
        Ok(())
    }
}
