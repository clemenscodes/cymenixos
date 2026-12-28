pub mod division_request;
pub mod kind_file;
pub mod parts;

use std::collections::BTreeSet;

use crate::Error;
use crate::card::access::answered_need;
use crate::card::decryption::CardDecryption;
use crate::composition::Composition;
use crate::entry::presence::Presence;
use crate::port::file_system::FileSystem;
use crate::port::secret::decryption::card_recipient::CardRecipient;
use crate::port::secret::decryption::decryption_request::DecryptionRequest;
use crate::port::secret::encryption::SecretEncryption;
use division_request::DivisionRequest;
use kind_file::KindFile;
use parts::SecretDivisionParts;

pub struct SecretDivision<C: Composition> {
    card_decryption: CardDecryption<C>,
    secret_encryption: C::SecretEncryption,
    file_system: C::FileSystem,
}

struct Assignment {
    encrypted_file: String,
    text: String,
}

impl<C: Composition> From<SecretDivisionParts<C>> for SecretDivision<C> {
    fn from(parts: SecretDivisionParts<C>) -> Self {
        let SecretDivisionParts {
            card_decryption,
            secret_encryption,
            file_system,
        } = parts;
        Self {
            card_decryption,
            secret_encryption,
            file_system,
        }
    }
}

fn division_error(description: &impl ToString) -> Error {
    Error::Secret {
        description: description.to_string(),
    }
}

fn segment_validity(segment: &str) -> bool {
    !segment.is_empty() && segment != "." && segment != ".." && !segment.contains('/')
}

fn kind_file_name<'request>(kind_files: &'request [KindFile], kind: &str) -> Option<&'request str> {
    kind_files
        .iter()
        .find(|kind_file| kind_file.kind == kind)
        .map(|kind_file| kind_file.file_name.as_str())
}

impl<C: Composition> SecretDivision<C> {
    pub fn try_read_card_recipients(&self) -> Result<Vec<CardRecipient>, Error> {
        let card_recipients = self
            .card_decryption
            .try_read_card_recipients(&answered_need)
            .map_err(|error| division_error(&error))?;
        if card_recipients.is_empty() {
            return Err(division_error(
                &"no card is reachable, so no recipient seals the document",
            ));
        }
        Ok(card_recipients)
    }

    fn try_find_recipients(
        &self,
        request: &DivisionRequest,
        announcement: &dyn Fn(&[CardRecipient]),
    ) -> Result<Vec<String>, Error> {
        if !request.recipients.is_empty() {
            return Ok(request.recipients.clone());
        }
        let card_recipients = self.try_read_card_recipients()?;
        announcement(&card_recipients);
        Ok(card_recipients
            .into_iter()
            .map(|card_recipient| card_recipient.recipient)
            .collect())
    }

    pub fn try_divide(
        &self,
        request: &DivisionRequest,
        announcement: &dyn Fn(&[CardRecipient]),
    ) -> Result<Vec<String>, Error> {
        let recipients = self.try_find_recipients(request, announcement)?;
        if request.kind_files.is_empty() {
            return Err(division_error(
                &"a divided document names at least one kind and its file",
            ));
        }
        let decryption_request = DecryptionRequest {
            purpose: Some(format!("the division of {}", request.document)),
            encrypted_files: vec![request.document.clone()],
        };
        let content = self
            .card_decryption
            .try_decrypt_secrets(&decryption_request)
            .map_err(|error| division_error(&error))?
            .into_iter()
            .next()
            .ok_or_else(|| division_error(&format!("no plaintext of {}", request.document)))?;
        let text = String::from_utf8(content)
            .map_err(|_| division_error(&format!("{} is no text", request.document)))?;
        let assignments = self.try_compose_assignments(request, &text)?;
        self.try_refuse_present_files(&assignments)?;
        let mut encrypted_files = Vec::new();
        for assignment in assignments {
            let text = assignment.text.as_bytes();
            self.secret_encryption
                .try_encrypt_secret(text, &recipients, &assignment.encrypted_file)
                .map_err(|error| division_error(&error))?;
            encrypted_files.push(assignment.encrypted_file);
        }
        Ok(encrypted_files)
    }

    fn try_compose_assignments(
        &self,
        request: &DivisionRequest,
        text: &str,
    ) -> Result<Vec<Assignment>, Error> {
        let mut assignments = Vec::new();
        let mut targets = BTreeSet::new();
        for (index, line) in text.lines().enumerate() {
            if line.trim().is_empty() {
                continue;
            }
            let position = index + 1;
            let Some((key, value)) = line.split_once('=') else {
                return Err(division_error(&format!(
                    "line {position} of {} has no `=`",
                    request.document
                )));
            };
            let Some((group, kind)) = key.rsplit_once('_') else {
                return Err(division_error(&format!(
                    "the key {key} of line {position} names no kind after `_`"
                )));
            };
            let Some(file_name) = kind_file_name(&request.kind_files, kind) else {
                return Err(division_error(&format!(
                    "the kind {kind} of line {position} has no file"
                )));
            };
            if !segment_validity(group) || !segment_validity(file_name) {
                return Err(division_error(&format!(
                    "the key {key} of line {position} yields no valid path"
                )));
            }
            let secret_path = format!("{}/{group}/{file_name}", request.directory);
            let encrypted_file = self.secret_encryption.encrypted_file(&secret_path);
            if !targets.insert(encrypted_file.clone()) {
                return Err(division_error(&format!("two lines name {encrypted_file}")));
            }
            assignments.push(Assignment {
                encrypted_file,
                text: value.to_owned(),
            });
        }
        if assignments.is_empty() {
            return Err(division_error(&format!(
                "{} contains no line",
                request.document
            )));
        }
        Ok(assignments)
    }

    fn try_refuse_present_files(&self, assignments: &[Assignment]) -> Result<(), Error> {
        for assignment in assignments {
            let presence = self
                .file_system
                .try_read_presence(&assignment.encrypted_file)
                .map_err(|error| division_error(&error))?;
            if presence != Presence::Absence {
                return Err(division_error(&format!(
                    "{} exists, and a division never replaces a file",
                    assignment.encrypted_file
                )));
            }
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::card::decryption::decryption_reach::DecryptionReach;
    use crate::fixture::card_decryption::card_decryption_factory;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::file_system::FileSystemFixture;
    use crate::fixture::secret::decryption::SecretDecryptionFixture;
    use crate::fixture::secret::encryption::SecretEncryptionFixture;

    const DOCUMENT: &str =
        "home_uuid=Home Network\nhome_psk=first passphrase\n\noffice_psk=second\n";

    fn division_factory(
        secret_decryption: SecretDecryptionFixture,
        file_system: FileSystemFixture,
    ) -> SecretDivision<CompositionFixture> {
        SecretDivision::from(SecretDivisionParts {
            card_decryption: card_decryption_factory(DecryptionReach::Race, secret_decryption),
            secret_encryption: SecretEncryptionFixture::default(),
            file_system,
        })
    }

    fn no_announcement(_card_recipients: &[CardRecipient]) {}

    fn request_factory() -> DivisionRequest {
        DivisionRequest {
            document: "/machine/connection/secrets.age".to_owned(),
            directory: "/machine/connection".to_owned(),
            kind_files: vec![
                KindFile {
                    kind: "psk".to_owned(),
                    file_name: "passphrase".to_owned(),
                },
                KindFile {
                    kind: "uuid".to_owned(),
                    file_name: "secret_name".to_owned(),
                },
            ],
            recipients: vec!["first".to_owned(), "second".to_owned()],
        }
    }

    #[test]
    fn a_division_seals_every_line_by_its_group_and_kind_for_every_recipient() {
        let division = division_factory(
            SecretDecryptionFixture::with_secret(DOCUMENT),
            FileSystemFixture::default(),
        );

        let outcome = division.try_divide(&request_factory(), &no_announcement);

        assert_eq!(
            outcome,
            Ok(vec![
                "/machine/connection/home/secret_name.encrypted".to_owned(),
                "/machine/connection/home/passphrase.encrypted".to_owned(),
                "/machine/connection/office/passphrase.encrypted".to_owned(),
            ])
        );
        assert_eq!(
            division.secret_encryption.records(),
            vec![
                "Home Network for first second into /machine/connection/home/secret_name.encrypted",
                "first passphrase for first second into /machine/connection/home/passphrase.encrypted",
                "second for first second into /machine/connection/office/passphrase.encrypted",
            ]
        );
        assert_eq!(
            division.card_decryption.secret_decryption().files(),
            vec!["/machine/connection/secrets.age".to_owned()]
        );
    }

    #[test]
    fn a_division_asks_the_cards_for_the_division_of_its_document() {
        let division = division_factory(
            SecretDecryptionFixture::with_secret(DOCUMENT),
            FileSystemFixture::default(),
        );

        let outcome = division.try_divide(&request_factory(), &no_announcement);

        assert!(outcome.is_ok());
        assert_eq!(
            division.card_decryption.secret_decryption().purposes(),
            vec![Some(
                "the division of /machine/connection/secrets.age".to_owned()
            )]
        );
    }

    #[test]
    fn a_division_writes_no_file_while_one_of_its_files_exists() {
        let file_system = FileSystemFixture::default();
        file_system.insert_text("/machine/connection/office/passphrase.encrypted", "sealed");
        let division =
            division_factory(SecretDecryptionFixture::with_secret(DOCUMENT), file_system);

        let outcome = division.try_divide(&request_factory(), &no_announcement);

        assert_eq!(
            outcome,
            Err(Error::Secret {
                description: "/machine/connection/office/passphrase.encrypted exists, and a \
                              division never replaces a file"
                    .to_owned(),
            })
        );
        assert_eq!(division.secret_encryption.records(), Vec::<String>::new());
    }

    #[test]
    fn a_kind_without_a_file_is_an_error_before_anything_is_sealed() {
        let division = division_factory(
            SecretDecryptionFixture::with_secret("home_wep=old\n"),
            FileSystemFixture::default(),
        );

        let outcome = division.try_divide(&request_factory(), &no_announcement);

        assert_eq!(
            outcome,
            Err(Error::Secret {
                description: "the kind wep of line 1 has no file".to_owned(),
            })
        );
        assert_eq!(division.secret_encryption.records(), Vec::<String>::new());
    }

    #[test]
    fn a_line_without_an_assignment_or_a_kind_is_an_error() {
        let assignment_absence = division_factory(
            SecretDecryptionFixture::with_secret("home\n"),
            FileSystemFixture::default(),
        );
        let kind_absence = division_factory(
            SecretDecryptionFixture::with_secret("home=value\n"),
            FileSystemFixture::default(),
        );

        let outcomes = [
            assignment_absence.try_divide(&request_factory(), &no_announcement),
            kind_absence.try_divide(&request_factory(), &no_announcement),
        ];

        assert_eq!(
            outcomes,
            [
                Err(Error::Secret {
                    description: "line 1 of /machine/connection/secrets.age has no `=`".to_owned(),
                }),
                Err(Error::Secret {
                    description: "the key home of line 1 names no kind after `_`".to_owned(),
                }),
            ]
        );
    }

    #[test]
    fn a_group_that_leaves_the_directory_is_an_error() {
        let division = division_factory(
            SecretDecryptionFixture::with_secret(".._psk=value\n"),
            FileSystemFixture::default(),
        );

        let outcome = division.try_divide(&request_factory(), &no_announcement);

        assert_eq!(
            outcome,
            Err(Error::Secret {
                description: "the key .._psk of line 1 yields no valid path".to_owned(),
            })
        );
    }

    #[test]
    fn a_division_without_recipients_or_kinds_decrypts_nothing() {
        let division = division_factory(
            SecretDecryptionFixture::with_secret(DOCUMENT),
            FileSystemFixture::default(),
        );
        let recipient_absence = DivisionRequest {
            recipients: Vec::new(),
            ..request_factory()
        };
        let kind_absence = DivisionRequest {
            kind_files: Vec::new(),
            ..request_factory()
        };

        let outcomes = [
            division.try_divide(&recipient_absence, &no_announcement),
            division.try_divide(&kind_absence, &no_announcement),
        ];

        assert!(outcomes.iter().all(Result::is_err));
        assert_eq!(
            division.card_decryption.secret_decryption().files(),
            Vec::<String>::new()
        );
    }

    #[test]
    fn the_recipients_of_the_first_card_that_answers_are_the_recipients_of_a_division() {
        let card_recipients = [
            CardRecipient {
                serial: "14700001".to_owned(),
                recipient: "first".to_owned(),
            },
            CardRecipient {
                serial: "14700002".to_owned(),
                recipient: "second".to_owned(),
            },
        ];
        let division = division_factory(
            SecretDecryptionFixture::with_card_recipients(DOCUMENT, &card_recipients),
            FileSystemFixture::default(),
        );

        let outcome = division.try_read_card_recipients();

        let expectation = card_recipients.iter().take(1).cloned().collect();
        assert_eq!(outcome, Ok(expectation));
    }

    #[test]
    fn a_division_that_reaches_no_card_has_no_recipient() {
        let division = division_factory(
            SecretDecryptionFixture::with_secret(DOCUMENT),
            FileSystemFixture::default(),
        );

        let outcome = division.try_read_card_recipients();

        assert_eq!(
            outcome,
            Err(Error::Secret {
                description: "no card is reachable, so no recipient seals the document".to_owned(),
            })
        );
    }

    #[test]
    fn a_document_no_card_opens_is_an_error_and_seals_nothing() {
        let division = division_factory(
            SecretDecryptionFixture::with_refusal(),
            FileSystemFixture::default(),
        );

        let outcome = division.try_divide(&request_factory(), &no_announcement);

        assert!(outcome.is_err());
        assert_eq!(division.secret_encryption.records(), Vec::<String>::new());
    }
}
