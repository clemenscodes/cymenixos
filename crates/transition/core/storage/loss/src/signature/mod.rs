use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::format::Format;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Signature {
    Absence,
    Presence { format: Format },
}

impl Layer for Signature {
    type Layer = DomainLayer;
}

impl ValueObject for Signature {}

impl Signature {
    #[must_use]
    pub fn maybe_format(&self) -> Option<&Format> {
        match self {
            Self::Absence => None,
            Self::Presence { format } => Some(format),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_signature_names_the_format_it_found() {
        let presence = Signature::Presence {
            format: Format::from("gpt"),
        };

        let formats = [presence.maybe_format(), Signature::Absence.maybe_format()];

        assert_eq!(formats, [Some(&Format::from("gpt")), None]);
    }
}
