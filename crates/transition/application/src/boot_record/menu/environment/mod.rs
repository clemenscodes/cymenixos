pub mod parts;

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

    #[must_use]
    pub fn text(&self, entry: &str) -> String {
        let mut text = self.template.replace("@entry@", entry);
        while text.len() < self.size {
            text.push_str(&self.filler);
        }
        text
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_environment_fills_its_template_up_to_its_size() {
        let parts = EnvironmentParts {
            path: "/boot/grub/grubenv".to_owned(),
            template: "# block\nnext_entry=@entry@\n".to_owned(),
            size: 40,
            filler: "#".to_owned(),
        };
        let environment = Environment::from(parts);

        let text = environment.text("flavors>eac>eac-2");

        assert_eq!(text, "# block\nnext_entry=flavors>eac>eac-2\n###");
        assert_eq!(text.len(), 40);
    }
}
