use crate::port::secret::decryption::decryption_request::DecryptionRequest;
use crate::port::secret::decryption::pin_tries::PinTries;
use crate::port::secret::decryption::token_location::TokenLocation;

const DIGEST_LENGTH: usize = 32;

fn file_name(path: &str) -> &str {
    let name = path.rsplit('/').next().unwrap_or(path);
    match name.split_at_checked(DIGEST_LENGTH) {
        Some((digest, rest))
            if rest.starts_with('-')
                && digest
                    .bytes()
                    .all(|byte| byte.is_ascii_lowercase() || byte.is_ascii_digit()) =>
        {
            &rest[1..]
        }
        Some(_) | None => name,
    }
}

#[must_use]
pub fn readable_subject(encrypted_files: &[String]) -> String {
    let names: Vec<&str> = encrypted_files.iter().map(|path| file_name(path)).collect();
    names.join(", ")
}

#[must_use]
pub fn purpose_text(request: &DecryptionRequest) -> String {
    match &request.purpose {
        Some(purpose) => purpose.clone(),
        None => readable_subject(&request.encrypted_files),
    }
}

#[must_use]
pub fn race_line(locations: &[TokenLocation], purpose: &str) -> String {
    let names = location_names(locations).join(", ");
    format!("cymenixos: PIV of {names} race for {purpose}")
}

#[must_use]
pub fn location_names(locations: &[TokenLocation]) -> Vec<String> {
    locations.iter().map(ToString::to_string).collect()
}

#[must_use]
pub fn key_request_line(locations: &[TokenLocation]) -> String {
    let names: Vec<String> = locations
        .iter()
        .map(|location| match location {
            TokenLocation::Here => "here".to_owned(),
            TokenLocation::Machine { name } => format!("in {name}"),
        })
        .collect();
    format!(
        "cymenixos: reads the age keys of the PIV cards {}",
        names.join(", ")
    )
}

#[must_use]
pub fn key_absence_line(location: &TokenLocation, serial: &str) -> String {
    format!("cymenixos: PIV of {location}: card {serial} has no key of age")
}

#[must_use]
pub fn card_lines(slot_text: &str, serial_text: &str) -> String {
    format!("Applet: PIV\nSlot: {slot_text}, age key\nCards: {serial_text}")
}

#[must_use]
pub fn touch_notice_text(purpose: &str, card_lines: &str) -> String {
    format!(
        "Touch a blinking card to decrypt {purpose}.\n\n{card_lines}\n\nAny other blinking card \
         stops by itself after its timeout. You don't need to touch it."
    )
}

#[must_use]
pub fn decryption_line(location: &TokenLocation, purpose: &str) -> String {
    format!("cymenixos: {location} decrypted {purpose}")
}

#[must_use]
pub fn pin_prompt(subject: &str, card_lines: &str, maybe_refusal: Option<PinTries>) -> String {
    let request = format!(
        "Enter the PIV PIN to decrypt {subject}.\n\n{card_lines}\n\nAfter that, a second window \
         asks you to touch a card."
    );
    match maybe_refusal {
        None => request,
        Some(PinTries::Plenty | PinTries::Locked) => format!("Wrong PIN.\n\n{request}"),
        Some(PinTries::Low) => format!("Wrong PIN. Few tries left.\n\n{request}"),
        Some(PinTries::Final) => {
            format!("Wrong PIN. One try left. The next wrong PIN locks the card.\n\n{request}")
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const CARD_LINES: &str = "Applet: PIV\nSlot: 82, age key\nCards: 31861924, 31631244";

    fn request_factory(purpose: Option<&str>) -> DecryptionRequest {
        DecryptionRequest {
            purpose: purpose.map(str::to_owned),
            encrypted_files: vec![
                "/nix/store/0123456789abcdefghijklmnopqrstuv-secret_name.age".to_owned(),
                "/nix/store/0123456789abcdefghijklmnopqrstuv-passphrase.age".to_owned(),
            ],
        }
    }

    #[test]
    fn the_window_of_a_touch_names_the_purpose_the_applet_the_slot_and_the_cards() {
        let lines = card_lines("82", "31861924, 31631244");

        let text = touch_notice_text("passphrase.age", &lines);

        assert_eq!(
            text,
            "Touch a blinking card to decrypt passphrase.age.\n\nApplet: PIV\nSlot: 82, age \
             key\nCards: 31861924, 31631244\n\nAny other blinking card stops by itself after its \
             timeout. You don't need to touch it."
        );
    }

    #[test]
    fn a_request_for_the_keys_names_every_location_once() {
        let locations = vec![
            TokenLocation::Here,
            TokenLocation::from("nani"),
            TokenLocation::from("oro"),
        ];

        let line = key_request_line(&locations);

        assert_eq!(
            line,
            "cymenixos: reads the age keys of the PIV cards here, in nani, in oro"
        );
    }

    #[test]
    fn the_race_names_its_purpose_and_never_a_file() {
        let request = request_factory(Some("the passphrase of the disks of oro"));
        let locations = [
            TokenLocation::Here,
            TokenLocation::Machine {
                name: "nani".to_owned(),
            },
        ];

        let line = race_line(&locations, &purpose_text(&request));

        assert_eq!(
            line,
            "cymenixos: PIV of the card here, the card in nani race for the passphrase of the \
             disks of oro"
        );
    }

    #[test]
    fn a_decryption_is_reported_once_by_its_purpose() {
        let request = request_factory(Some("the sealed keys of oro"));

        let line = decryption_line(&TokenLocation::Here, &purpose_text(&request));

        assert_eq!(
            line,
            "cymenixos: the card here decrypted the sealed keys of oro"
        );
    }

    #[test]
    fn a_request_without_a_purpose_names_its_file_without_the_store() {
        let request = DecryptionRequest {
            purpose: None,
            encrypted_files: vec![
                "/nix/store/0123456789abcdefghijklmnopqrstuv-passphrase.age".to_owned(),
            ],
        };

        let purpose = purpose_text(&request);

        assert_eq!(purpose, "passphrase.age");
    }

    #[test]
    fn a_message_names_a_file_without_its_directory_and_without_the_digest_of_the_store() {
        let encrypted_files = vec![
            "/nix/store/0123456789abcdefghijklmnopqrstuv-passphrase.age".to_owned(),
            "/home/owner/oro/secrets/wifi.age".to_owned(),
        ];

        assert_eq!(
            readable_subject(&encrypted_files),
            "passphrase.age, wifi.age"
        );
    }

    #[test]
    fn the_request_for_a_pin_names_the_purpose_the_applet_the_slot_and_the_cards() {
        let prompt = pin_prompt("the sealed keys of oro", CARD_LINES, None);

        assert_eq!(
            prompt,
            "Enter the PIV PIN to decrypt the sealed keys of oro.\n\nApplet: PIV\nSlot: 82, age \
             key\nCards: 31861924, 31631244\n\nAfter that, a second window asks you to touch a \
             card."
        );
    }

    #[test]
    fn a_wrong_pin_heads_the_next_request_with_the_tries_the_card_has_left() {
        let subject = "passphrase.age";
        let request = format!(
            "Enter the PIV PIN to decrypt passphrase.age.\n\n{CARD_LINES}\n\nAfter that, a second \
             window asks you to touch a card."
        );

        let plenty = pin_prompt(subject, CARD_LINES, Some(PinTries::Plenty));
        let low = pin_prompt(subject, CARD_LINES, Some(PinTries::Low));
        let final_try = pin_prompt(subject, CARD_LINES, Some(PinTries::Final));

        assert_eq!(plenty, format!("Wrong PIN.\n\n{request}"));
        assert_eq!(low, format!("Wrong PIN. Few tries left.\n\n{request}"));
        assert_eq!(
            final_try,
            format!("Wrong PIN. One try left. The next wrong PIN locks the card.\n\n{request}")
        );
    }
}
