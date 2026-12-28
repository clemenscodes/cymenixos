use crate::card::race_decision::RaceDecision;
use crate::port::secret::decryption::card_recipient::CardRecipient;
use crate::port::secret::decryption::location_recipients::LocationRecipients;
use crate::port::secret::decryption::plaintext_answer::PlaintextAnswer;
use crate::port::secret::decryption::plaintext_outcome::PlaintextOutcome;

#[must_use]
pub fn maybe_winner(outcomes: &[PlaintextOutcome]) -> Option<&PlaintextOutcome> {
    outcomes
        .iter()
        .find(|outcome| matches!(outcome.answer, PlaintextAnswer::Plaintexts { .. }))
}

#[must_use]
pub fn plaintext_decision(outcomes: &[PlaintextOutcome]) -> RaceDecision {
    if maybe_winner(outcomes).is_some() {
        RaceDecision::Closed
    } else {
        RaceDecision::Open
    }
}

#[must_use]
pub fn gathered_recipients(answers: &[LocationRecipients]) -> Vec<CardRecipient> {
    let mut recipients: Vec<CardRecipient> = Vec::new();
    for card_recipient in answers.iter().flat_map(|answer| &answer.recipients) {
        if !recipients.contains(card_recipient) {
            recipients.push(card_recipient.clone());
        }
    }
    recipients
}

#[cfg(test)]
mod tests {
    use super::*;

    fn outcome_factory(position: usize, plaintext: Result<&str, &str>) -> PlaintextOutcome {
        let answer = match plaintext {
            Ok(text) => PlaintextAnswer::Plaintexts {
                plaintexts: vec![text.as_bytes().to_vec()],
            },
            Err(description) => PlaintextAnswer::Failure {
                description: description.to_owned(),
            },
        };
        PlaintextOutcome { position, answer }
    }

    #[test]
    fn the_first_worker_that_decrypts_wins_the_race() {
        let outcomes = [
            outcome_factory(2, Err("no token")),
            outcome_factory(0, Ok("passphrase")),
            outcome_factory(1, Ok("passphrase")),
        ];

        let winner = maybe_winner(&outcomes);

        assert_eq!(winner.map(|outcome| outcome.position), Some(0));
    }

    #[test]
    fn a_race_whose_workers_all_failed_has_no_winner() {
        let outcomes = [
            outcome_factory(0, Err("no token")),
            outcome_factory(1, Err("PIN refused")),
        ];

        let winner = maybe_winner(&outcomes);

        assert_eq!(winner, None);
    }

    #[test]
    fn a_race_is_decided_once_a_card_decrypted_and_not_by_a_failure() {
        let failure = outcome_factory(0, Err("PIN refused"));
        let answer = outcome_factory(1, Ok("passphrase"));

        let failed_race = plaintext_decision(core::slice::from_ref(&failure));
        let answered_race = plaintext_decision(&[failure, answer]);

        assert_eq!(failed_race, RaceDecision::Open);
        assert_eq!(answered_race, RaceDecision::Closed);
    }

    #[test]
    fn a_card_that_two_locations_name_is_gathered_once() {
        let recipient = CardRecipient {
            serial: "15580510".to_owned(),
            recipient: "age1yubikey1first".to_owned(),
        };
        let answer = |position: usize| LocationRecipients {
            position,
            recipients: vec![recipient.clone()],
        };

        let recipients = gathered_recipients(&[answer(1), answer(0)]);

        assert_eq!(recipients, vec![recipient.clone()]);
    }
}
