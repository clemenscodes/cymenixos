use super::pin_tries::PinTries;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum PinAnswer {
    Acceptance,
    Refusal { tries: PinTries },
}
