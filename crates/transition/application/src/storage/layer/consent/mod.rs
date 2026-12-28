use transition_core_storage_layer::consent;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Consent {
    Refusal,
    Overwrite,
}

impl From<Consent> for consent::Consent {
    fn from(consent: Consent) -> Self {
        match consent {
            Consent::Refusal => Self::Refusal,
            Consent::Overwrite => Self::Overwrite,
        }
    }
}

impl From<consent::Consent> for Consent {
    fn from(consent: consent::Consent) -> Self {
        match consent {
            consent::Consent::Refusal => Self::Refusal,
            consent::Consent::Overwrite => Self::Overwrite,
        }
    }
}
