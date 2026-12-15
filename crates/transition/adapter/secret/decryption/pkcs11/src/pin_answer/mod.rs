use cryptoki::session::Session;

use crate::pin_tries::PinTries;

pub enum PinAnswer {
    Acceptance { session: Session },
    Refusal { tries: PinTries },
}
