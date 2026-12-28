use crate::card::race_decision::RaceDecision;
use crate::port::card_reader::CardGathering;
use crate::port::card_reader::assertion_outcome::AssertionOutcome;
use crate::port::card_reader::card_reach::CardReach;
use crate::port::card_reader::device_outcome::DeviceOutcome;
use crate::port::card_reader::location_answer::LocationAnswer;
use crate::port::card_reader::location_outcome::LocationOutcome;

#[must_use]
pub fn maybe_winner(outcomes: &[LocationOutcome]) -> Option<&LocationOutcome> {
    outcomes.iter().find(|outcome| {
        matches!(
            &outcome.answer,
            LocationAnswer::Secrets { secrets } if !secrets.is_empty()
        )
    })
}

#[must_use]
pub fn location_decision(gathering: CardGathering, outcomes: &[LocationOutcome]) -> RaceDecision {
    let decided = match gathering {
        CardGathering::Race => maybe_winner(outcomes).is_some(),
        CardGathering::Collection { card_count } => {
            card_count > 0 && collected_secrets(outcomes).len() >= card_count
        }
    };
    if decided {
        RaceDecision::Closed
    } else {
        RaceDecision::Open
    }
}

#[must_use]
pub fn collected_secrets(outcomes: &[LocationOutcome]) -> Vec<String> {
    let mut ordered_outcomes: Vec<&LocationOutcome> = outcomes.iter().collect();
    ordered_outcomes.sort_by_key(|outcome| outcome.position);
    let mut collection = Vec::new();
    for outcome in ordered_outcomes {
        let LocationAnswer::Secrets { secrets } = &outcome.answer else {
            continue;
        };
        for secret in secrets {
            if !collection.contains(secret) {
                collection.push(secret.clone());
            }
        }
    }
    collection
}

#[must_use]
pub fn repeated_positions(
    gathering: CardGathering,
    reach: CardReach,
    outcomes: &[DeviceOutcome],
) -> Vec<usize> {
    let answered = device_secrets(outcomes).len();
    let decided = match (gathering, reach) {
        (CardGathering::Race, _) => answered > 0,
        (CardGathering::Collection { card_count }, _) if card_count > 0 => answered >= card_count,
        (CardGathering::Collection { .. }, CardReach::Here) => false,
        (CardGathering::Collection { .. }, CardReach::Everywhere) => true,
    };
    if decided {
        return Vec::new();
    }
    outcomes
        .iter()
        .filter(|outcome| matches!(outcome.assertion, AssertionOutcome::Refusal))
        .map(|outcome| outcome.position)
        .collect()
}

#[must_use]
pub fn device_secrets(outcomes: &[DeviceOutcome]) -> Vec<String> {
    let mut collection = Vec::new();
    for outcome in outcomes {
        let AssertionOutcome::Secrets { secrets } = &outcome.assertion else {
            continue;
        };
        for secret in secrets {
            if !collection.contains(secret) {
                collection.push(secret.clone());
            }
        }
    }
    collection
}

#[must_use]
pub fn answer_presence(outcomes: &[DeviceOutcome]) -> bool {
    outcomes.iter().any(|outcome| {
        matches!(
            &outcome.assertion,
            AssertionOutcome::Secrets { secrets } if !secrets.is_empty()
        )
    })
}

#[must_use]
pub fn device_decision(gathering: CardGathering, outcomes: &[DeviceOutcome]) -> RaceDecision {
    if gathering == CardGathering::Race && answer_presence(outcomes) {
        RaceDecision::Closed
    } else {
        RaceDecision::Open
    }
}

#[must_use]
pub fn merged_outcomes(
    outcomes: Vec<DeviceOutcome>,
    positions: &[usize],
    renewed: Vec<DeviceOutcome>,
) -> Vec<DeviceOutcome> {
    let mut merged: Vec<DeviceOutcome> = outcomes
        .into_iter()
        .filter(|outcome| !positions.contains(&outcome.position))
        .collect();
    merged.extend(renewed.into_iter().filter_map(|outcome| {
        let position = positions.get(outcome.position).copied()?;
        Some(DeviceOutcome {
            position,
            assertion: outcome.assertion,
        })
    }));
    merged.sort_by_key(|outcome| outcome.position);
    merged
}

#[cfg(test)]
mod tests {
    use super::*;

    fn outcome_factory(position: usize, secrets: Result<&[&str], &str>) -> LocationOutcome {
        let answer = match secrets {
            Ok(secrets) => LocationAnswer::Secrets {
                secrets: secrets.iter().copied().map(str::to_owned).collect(),
            },
            Err(description) => LocationAnswer::Failure {
                description: description.to_owned(),
            },
        };
        LocationOutcome { position, answer }
    }

    #[test]
    fn a_card_whose_touch_ran_out_is_asked_again_until_every_declared_card_answered() {
        let answered = DeviceOutcome {
            position: 0,
            assertion: AssertionOutcome::Secrets {
                secrets: vec!["first".to_owned()],
            },
        };
        let missed = DeviceOutcome {
            position: 1,
            assertion: AssertionOutcome::Refusal,
        };
        let outcomes = [answered.clone(), missed];
        let coordinator = CardReach::Everywhere;

        let declared_two = repeated_positions(
            CardGathering::Collection { card_count: 2 },
            coordinator,
            &outcomes,
        );
        let declared_single = repeated_positions(
            CardGathering::Collection { card_count: 1 },
            coordinator,
            &outcomes,
        );
        let race = repeated_positions(CardGathering::Race, coordinator, &outcomes);

        assert_eq!(declared_two, vec![1]);
        assert_eq!(declared_single, Vec::<usize>::new());
        assert_eq!(race, Vec::<usize>::new());
    }

    #[test]
    fn a_touch_that_ran_out_reads_as_a_refusal_of_fido2_assert_and_is_asked_again() {
        let ran_out = DeviceOutcome {
            position: 0,
            assertion: AssertionOutcome::Refusal,
        };
        let without_credential = DeviceOutcome {
            position: 1,
            assertion: AssertionOutcome::CredentialAbsence,
        };
        let outcomes = [ran_out, without_credential];

        let race = repeated_positions(CardGathering::Race, CardReach::Everywhere, &outcomes);
        let collection = repeated_positions(
            CardGathering::Collection { card_count: 2 },
            CardReach::Everywhere,
            &outcomes,
        );

        assert_eq!(race, vec![0]);
        assert_eq!(collection, vec![0]);
    }

    #[test]
    fn a_location_in_the_race_of_another_machine_asks_its_cards_again_until_the_race_is_decided() {
        let answered = DeviceOutcome {
            position: 0,
            assertion: AssertionOutcome::Secrets {
                secrets: vec!["first".to_owned()],
            },
        };
        let ran_out = DeviceOutcome {
            position: 1,
            assertion: AssertionOutcome::Refusal,
        };
        let outcomes = [answered, ran_out];
        let every_card = CardGathering::Collection { card_count: 0 };

        let location = repeated_positions(every_card, CardReach::Here, &outcomes);
        let coordinator = repeated_positions(every_card, CardReach::Everywhere, &outcomes);
        let race = repeated_positions(CardGathering::Race, CardReach::Here, &outcomes);

        assert_eq!(location, vec![1]);
        assert_eq!(coordinator, Vec::<usize>::new());
        assert_eq!(race, Vec::<usize>::new());
    }

    #[test]
    fn an_outcome_asked_again_replaces_the_former_outcome_of_its_device() {
        let outcome = |position: usize, secret: Option<&str>| DeviceOutcome {
            position,
            assertion: secret.map_or(AssertionOutcome::Refusal, |text| {
                AssertionOutcome::Secrets {
                    secrets: vec![text.to_owned()],
                }
            }),
        };
        let outcomes = vec![
            outcome(0, Some("first")),
            outcome(1, None),
            outcome(2, None),
        ];
        let renewed = vec![outcome(0, None), outcome(1, Some("third"))];

        let merged = merged_outcomes(outcomes, &[1, 2], renewed);

        assert_eq!(
            merged,
            vec![
                outcome(0, Some("first")),
                outcome(1, None),
                outcome(2, Some("third"))
            ]
        );
    }

    #[test]
    fn a_collection_is_decided_once_every_declared_card_answered_and_not_before() {
        let answer = |position: usize, secret: &str| LocationOutcome {
            position,
            answer: LocationAnswer::Secrets {
                secrets: vec![secret.to_owned()],
            },
        };
        let gathering = CardGathering::Collection { card_count: 2 };

        let single = location_decision(gathering, &[answer(0, "first")]);
        let both = location_decision(gathering, &[answer(0, "first"), answer(1, "second")]);
        let unbounded = location_decision(
            CardGathering::Collection { card_count: 0 },
            &[answer(0, "first"), answer(1, "second")],
        );

        assert_eq!(single, RaceDecision::Open);
        assert_eq!(both, RaceDecision::Closed);
        assert_eq!(unbounded, RaceDecision::Open);
    }

    #[test]
    fn a_collection_takes_the_secrets_of_every_location_that_answers_in_the_order_of_the_locations()
    {
        let outcomes = [
            outcome_factory(2, Ok(&["third", "first"])),
            outcome_factory(1, Err("connection refused")),
            outcome_factory(0, Ok(&["first", "second"])),
            outcome_factory(3, Ok(&[])),
        ];

        let collection = collected_secrets(&outcomes);

        assert_eq!(
            collection,
            vec!["first".to_owned(), "second".to_owned(), "third".to_owned()]
        );
    }

    #[test]
    fn the_secrets_of_the_devices_here_are_those_of_every_device_that_answers() {
        let outcomes = [
            DeviceOutcome {
                position: 0,
                assertion: AssertionOutcome::Refusal,
            },
            DeviceOutcome {
                position: 1,
                assertion: AssertionOutcome::Secrets {
                    secrets: vec!["first".to_owned()],
                },
            },
            DeviceOutcome {
                position: 2,
                assertion: AssertionOutcome::CredentialAbsence,
            },
            DeviceOutcome {
                position: 3,
                assertion: AssertionOutcome::Secrets {
                    secrets: vec!["second".to_owned()],
                },
            },
        ];

        let claimed_secrets = device_secrets(&outcomes);

        assert_eq!(
            claimed_secrets,
            vec!["first".to_owned(), "second".to_owned()]
        );
        assert!(answer_presence(&outcomes));
    }

    #[test]
    fn devices_without_a_credential_or_an_answer_end_no_race() {
        let outcomes = [
            DeviceOutcome {
                position: 0,
                assertion: AssertionOutcome::CredentialAbsence,
            },
            DeviceOutcome {
                position: 1,
                assertion: AssertionOutcome::Refusal,
            },
        ];

        let presence = answer_presence(&outcomes);

        assert!(!presence);
    }

    #[test]
    fn the_first_location_whose_cards_answer_wins_the_race() {
        let outcomes = [
            outcome_factory(1, Err("connection refused")),
            outcome_factory(2, Ok(&[])),
            outcome_factory(0, Ok(&["secret"])),
            outcome_factory(3, Ok(&["other"])),
        ];

        let winner = maybe_winner(&outcomes);

        assert_eq!(winner.map(|outcome| outcome.position), Some(0));
    }

    #[test]
    fn a_race_where_no_card_answers_has_no_winner() {
        let outcomes = [
            outcome_factory(0, Err("no card is plugged in")),
            outcome_factory(1, Ok(&[])),
        ];

        let winner = maybe_winner(&outcomes);

        assert_eq!(winner, None);
    }
}
