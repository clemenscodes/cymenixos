use super::CardChallenge;
use super::CardGathering;
use super::CredentialAbsence;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum CardRequest<'request> {
    Credential {
        relying_party: &'request str,
    },
    Secret {
        challenge: &'request CardChallenge,
        absence: CredentialAbsence,
        gathering: CardGathering,
    },
}

impl CardRequest<'_> {
    #[must_use]
    pub const fn gathering(&self) -> CardGathering {
        match self {
            Self::Credential { .. } => CardGathering::Collection { card_count: 0 },
            Self::Secret { gathering, .. } => *gathering,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_request_for_a_credential_waits_for_every_card() {
        let request = CardRequest::Credential {
            relying_party: "oro",
        };

        let gathering = request.gathering();

        assert_eq!(gathering, CardGathering::Collection { card_count: 0 });
    }
}
