pub mod parts;

use crate::Error;
use parts::EnvironmentParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Environment {
    path: String,
    template: String,
    size: usize,
    filler: String,
}

impl From<EnvironmentParts> for Environment {
    fn from(parts: EnvironmentParts) -> Self {
        let EnvironmentParts {
            path,
            template,
            size,
            filler,
        } = parts;
        Self {
            path,
            template,
            size,
            filler,
        }
    }
}

impl Environment {
    #[must_use]
    pub fn path(&self) -> &str {
        &self.path
    }

    pub fn try_compose_text(&self, entry: &str) -> Result<String, Error> {
        let mut text = self.template.replace("@entry@", entry);
        for character in self.filler.chars().cycle() {
            if text.len() + character.len_utf8() > self.size {
                break;
            }
            text.push(character);
        }
        if text.len() != self.size {
            return Err(Error::EnvironmentSize {
                path: self.path.clone(),
                size: self.size,
                length: text.len(),
            });
        }
        Ok(text)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn environment_factory(template: &str, size: usize, filler: &str) -> Environment {
        let parts = EnvironmentParts {
            path: "/boot/grub/grubenv".to_owned(),
            template: template.to_owned(),
            size,
            filler: filler.to_owned(),
        };
        Environment::from(parts)
    }

    #[test]
    fn an_environment_fills_its_template_up_to_its_size() {
        let environment = environment_factory("# block\nnext_entry=@entry@\n", 40, "#");

        let text = environment.try_compose_text("flavors>eac>eac-2");

        let expectation = "# block\nnext_entry=flavors>eac>eac-2\n###".to_owned();
        assert_eq!(text, Ok(expectation));
    }

    #[test]
    fn a_filler_of_several_characters_fills_exactly_up_to_the_size() {
        let environment = environment_factory("next_entry=@entry@\n", 20, "#-");

        let text = environment.try_compose_text("a");

        let expectation = "next_entry=a\n#-#-#-#".to_owned();
        assert_eq!(text, Ok(expectation));
    }

    #[test]
    fn an_empty_filler_that_leaves_bytes_missing_is_an_error() {
        let environment = environment_factory("next_entry=@entry@\n", 20, "");

        let text = environment.try_compose_text("a");

        let expectation = Err(Error::EnvironmentSize {
            path: "/boot/grub/grubenv".to_owned(),
            size: 20,
            length: 13,
        });
        assert_eq!(text, expectation);
    }

    #[test]
    fn a_template_longer_than_the_size_is_an_error() {
        let environment = environment_factory("next_entry=@entry@\n", 10, "#");

        let text = environment.try_compose_text("flavors>eac>eac-2");

        let expectation = Err(Error::EnvironmentSize {
            path: "/boot/grub/grubenv".to_owned(),
            size: 10,
            length: 29,
        });
        assert_eq!(text, expectation);
    }

    #[test]
    fn a_filler_whose_character_does_not_fit_the_last_byte_is_an_error() {
        let environment = environment_factory("@entry@", 4, "é");

        let text = environment.try_compose_text("a");

        let expectation = Err(Error::EnvironmentSize {
            path: "/boot/grub/grubenv".to_owned(),
            size: 4,
            length: 3,
        });
        assert_eq!(text, expectation);
    }
}
