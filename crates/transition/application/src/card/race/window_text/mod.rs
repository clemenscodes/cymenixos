use crate::port::card_reader::CardGathering;
use crate::port::card_reader::card_device::CardDevice;
use crate::port::card_reader::card_request::CardRequest;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum PinRefusal {
    Absence,
    Presence,
}

fn purpose(request: &CardRequest<'_>) -> String {
    match request {
        CardRequest::Credential { relying_party } => {
            format!("to create the resident credential of {relying_party}")
        }
        CardRequest::Secret { challenge, .. } => {
            format!("for the disks of {}", challenge.relying_party)
        }
    }
}

fn applet_lines(request: &CardRequest<'_>) -> String {
    match request {
        CardRequest::Credential { relying_party } => {
            format!("Applet: FIDO2, resident credential\nRelying party: {relying_party}")
        }
        CardRequest::Secret { challenge, .. } => format!(
            "Applet: FIDO2, hmac-secret\nRelying party: {}\nPIN: none",
            challenge.relying_party
        ),
    }
}

const fn closing_line(request: &CardRequest<'_>) -> &'static str {
    match request {
        CardRequest::Credential { .. } => {
            "Cards without this credential will then ask for their FIDO2 PIN."
        }
        CardRequest::Secret { .. } => "A card that answered stops blinking.",
    }
}

#[must_use]
pub fn notice_text(request: &CardRequest<'_>, answered: usize) -> String {
    let purpose = purpose(request);
    let applet_lines = applet_lines(request);
    let closing_line = closing_line(request);
    match request.gathering() {
        CardGathering::Race => format!(
            "Touch a blinking card {purpose}.\n\n{applet_lines}\n\nAll other cards stop blinking \
             immediately."
        ),
        CardGathering::Collection { card_count } if card_count > 0 => format!(
            "Touch each of your cards, one after another, {purpose}.\n\n{applet_lines}\nAnswered: \
             {answered} of {card_count}\n\n{closing_line}\nA card that is still blinking from the \
             PIV step may need a second touch."
        ),
        CardGathering::Collection { .. } => format!(
            "Touch every plugged card, one after another, {purpose}.\n\n{applet_lines}\nAnswered: \
             {answered}\n\n{closing_line}"
        ),
    }
}

#[must_use]
pub fn credential_pin_prompt(
    device: &CardDevice,
    relying_party: &str,
    refusal: PinRefusal,
) -> String {
    let request = format!(
        "Enter the FIDO2 PIN to create the resident credential of {relying_party}.\n\nApplet: \
         FIDO2\nRelying party: {relying_party}\nCard: {} at {}\n\nThen touch the card.",
        device.description, device.path
    );
    match refusal {
        PinRefusal::Absence => request,
        PinRefusal::Presence => {
            format!("Wrong FIDO2 PIN. Each wrong PIN costs the card a try.\n\n{request}")
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::port::card_reader::CardChallenge;
    use crate::port::card_reader::CredentialAbsence;

    #[test]
    fn the_window_names_the_applet_its_purpose_the_pin_and_the_cards_to_touch() {
        let challenge = CardChallenge {
            relying_party: "oro".to_owned(),
            salt: "AAEC".to_owned(),
        };
        let secret = |gathering| CardRequest::Secret {
            challenge: &challenge,
            absence: CredentialAbsence::Omission,
            gathering,
        };
        let credential = CardRequest::Credential {
            relying_party: "oro",
        };

        let race = notice_text(&secret(CardGathering::Race), 0);
        let collection = notice_text(&secret(CardGathering::Collection { card_count: 2 }), 1);
        let every_plugged = notice_text(&credential, 0);

        assert_eq!(
            race,
            "Touch a blinking card for the disks of oro.\n\nApplet: FIDO2, hmac-secret\nRelying \
             party: oro\nPIN: none\n\nAll other cards stop blinking immediately."
        );
        assert_eq!(
            collection,
            "Touch each of your cards, one after another, for the disks of oro.\n\nApplet: FIDO2, \
             hmac-secret\nRelying party: oro\nPIN: none\nAnswered: 1 of 2\n\nA card that answered \
             stops blinking.\nA card that is still blinking from the PIV step may need a second \
             touch."
        );
        assert_eq!(
            every_plugged,
            "Touch every plugged card, one after another, to create the resident credential of \
             oro.\n\nApplet: FIDO2, resident credential\nRelying party: oro\nAnswered: 0\n\nCards \
             without this credential will then ask for their FIDO2 PIN."
        );
    }

    #[test]
    fn a_refused_fido2_pin_is_asked_again_and_says_so() {
        let device = CardDevice {
            path: "/dev/hidraw0".to_owned(),
            description: "YubiKey".to_owned(),
        };

        let first = credential_pin_prompt(&device, "oro", PinRefusal::Absence);
        let again = credential_pin_prompt(&device, "oro", PinRefusal::Presence);

        assert_eq!(
            first,
            "Enter the FIDO2 PIN to create the resident credential of oro.\n\nApplet: \
             FIDO2\nRelying party: oro\nCard: YubiKey at /dev/hidraw0\n\nThen touch the card."
        );
        assert_eq!(
            again,
            "Wrong FIDO2 PIN. Each wrong PIN costs the card a try.\n\nEnter the FIDO2 PIN to \
             create the resident credential of oro.\n\nApplet: FIDO2\nRelying party: oro\nCard: \
             YubiKey at /dev/hidraw0\n\nThen touch the card."
        );
    }
}
