use cryptoki::slot::TokenInfo;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum PinTries {
    Plenty,
    Low,
    Final,
    Locked,
}

impl From<&TokenInfo> for PinTries {
    fn from(token_information: &TokenInfo) -> Self {
        if token_information.user_pin_locked() {
            Self::Locked
        } else if token_information.user_pin_final_try() {
            Self::Final
        } else if token_information.user_pin_count_low() {
            Self::Low
        } else {
            Self::Plenty
        }
    }
}
