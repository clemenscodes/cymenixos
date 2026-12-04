use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SecretPlacement {
    pub source: String,
    pub target: String,
}

impl Layer for SecretPlacement {
    type Layer = ApplicationLayer;
}

impl core::str::FromStr for SecretPlacement {
    type Err = String;

    fn from_str(text: &str) -> Result<Self, Self::Err> {
        let Some((source, target)) = text.split_once(':') else {
            return Err(format!("{text} names no target, use <source>:<target>"));
        };
        if !target.starts_with('/') {
            return Err(format!("the target {target} is no absolute path"));
        }
        Ok(Self {
            source: source.to_owned(),
            target: target.to_owned(),
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_secret_names_its_source_and_its_absolute_target() {
        let placement = "keys.txt:/persist/age/keys.txt".parse::<SecretPlacement>();

        let expectation = SecretPlacement {
            source: String::from("keys.txt"),
            target: String::from("/persist/age/keys.txt"),
        };
        assert_eq!(placement, Ok(expectation));
    }

    #[test]
    fn a_secret_without_an_absolute_target_is_refused() {
        assert!("keys.txt".parse::<SecretPlacement>().is_err());
        assert!("keys.txt:age/keys.txt".parse::<SecretPlacement>().is_err());
    }
}
