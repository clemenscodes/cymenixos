use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Sealing {
    salt: String,
}

impl Layer for Sealing {
    type Layer = DomainLayer;
}

impl ValueObject for Sealing {}

impl From<String> for Sealing {
    fn from(salt: String) -> Self {
        Self { salt }
    }
}

impl Sealing {
    #[must_use]
    pub fn salt(&self) -> &str {
        &self.salt
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_sealing_names_its_salt() {
        let salt = "KG6BYUy8TcrtQz5WM4l670zvx/poQWDnemOEJ5JmgZ8=".to_owned();

        let sealing = Sealing::from(salt);

        assert_eq!(
            sealing.salt(),
            "KG6BYUy8TcrtQz5WM4l670zvx/poQWDnemOEJ5JmgZ8="
        );
    }
}
