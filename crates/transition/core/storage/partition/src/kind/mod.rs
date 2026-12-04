use core::fmt;
use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Kind {
    Data,
    BiosBoot,
    EfiSystem,
}

impl fmt::Display for Kind {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Data => formatter.write_str("data"),
            Self::BiosBoot => formatter.write_str("bios boot"),
            Self::EfiSystem => formatter.write_str("efi system"),
        }
    }
}

impl Layer for Kind {
    type Layer = DomainLayer;
}

impl ValueObject for Kind {}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_kind_shows_its_words() {
        let kinds = [Kind::Data, Kind::BiosBoot, Kind::EfiSystem];

        let texts: Vec<String> = kinds.iter().map(Kind::to_string).collect();

        assert_eq!(texts, vec!["data", "bios boot", "efi system"]);
    }
}
