pub mod error;
pub mod header_stanza;
pub mod piv_recipient;
pub mod sealing_identity;

use std::fs;
use std::io::Write as _;
use std::path::Path;
use std::path::PathBuf;

use age::Encryptor;
use age::Recipient;
use age::armor::ArmoredWriter;
use age::armor::Format;
use age::x25519;
use transition_application::port::secret::encryption;
use transition_application::port::secret::encryption::recipient_coverage::RecipientCoverage;

use error::Error;
use error::program_error;
use header_stanza::HeaderStanza;
use header_stanza::try_read_recipient_stanzas;
use piv_recipient::PivRecipient;
use piv_recipient::RECIPIENT_PREFIX;
use sealing_identity::SealingIdentity;

const ENCRYPTED_EXTENSION: &str = ".age";
const X25519_TAG: &str = "X25519";
const PARTIAL_EXTENSION: &str = "partial";

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct SecretEncryption;

impl From<()> for SecretEncryption {
    fn from((): ()) -> Self {
        Self
    }
}

fn try_parse_recipient(text: &str) -> Result<Box<dyn Recipient>, Error> {
    if text.starts_with(RECIPIENT_PREFIX) {
        let recipient = PivRecipient::try_from(text)?;
        return Ok(Box::new(recipient));
    }
    let recipient = text
        .parse::<x25519::Recipient>()
        .map_err(|error| program_error(&format!("{text}: {error}")))?;
    Ok(Box::new(recipient))
}

pub fn try_encrypt_bytes(secret: &[u8], recipients: &[String]) -> Result<Vec<u8>, Error> {
    let parsed_recipients = recipients
        .iter()
        .map(|recipient| try_parse_recipient(recipient))
        .collect::<Result<Vec<Box<dyn Recipient>>, Error>>()?;
    let recipient_references = parsed_recipients.iter().map(|recipient| &**recipient);
    let encryptor =
        Encryptor::with_recipients(recipient_references).map_err(|error| program_error(&error))?;
    let mut content = Vec::new();
    let armored_writer = ArmoredWriter::wrap_output(&mut content, Format::AsciiArmor)
        .map_err(|error| program_error(&error))?;
    let mut writer = encryptor
        .wrap_output(armored_writer)
        .map_err(|error| program_error(&error))?;
    writer
        .write_all(secret)
        .map_err(|error| program_error(&error))?;
    writer
        .finish()
        .and_then(ArmoredWriter::finish)
        .map_err(|error| program_error(&error))?;
    Ok(content)
}

fn partial_file(path: &Path) -> PathBuf {
    let process = std::process::id();
    let mut name = path.file_name().unwrap_or_default().to_os_string();
    name.push(format!(".{process}.{PARTIAL_EXTENSION}"));
    path.with_file_name(name)
}

fn try_replace_file(path: &Path, content: &[u8]) -> Result<(), Error> {
    let file_error = |error: std::io::Error| program_error(&format!("{}: {error}", path.display()));
    if let Some(parent) = path.parent()
        && !parent.as_os_str().is_empty()
    {
        fs::create_dir_all(parent).map_err(file_error)?;
    }
    let maybe_permissions = match fs::metadata(path) {
        Ok(metadata) => Some(metadata.permissions()),
        Err(error) if error.kind() == std::io::ErrorKind::NotFound => None,
        Err(error) => return Err(file_error(error)),
    };
    let partial_path = partial_file(path);
    let writing = fs::OpenOptions::new()
        .write(true)
        .create_new(true)
        .open(&partial_path)
        .and_then(|mut file| {
            file.write_all(content)?;
            if let Some(permissions) = maybe_permissions {
                file.set_permissions(permissions)?;
            }
            file.sync_all()
        })
        .and_then(|()| fs::rename(&partial_path, path));
    if let Err(error) = writing {
        if let Err(removal_error) = fs::remove_file(&partial_path)
            && removal_error.kind() != std::io::ErrorKind::NotFound
        {
            let description = format!("{}: {removal_error}", partial_path.display());
            return Err(program_error(&description));
        }
        return Err(file_error(error));
    }
    Ok(())
}

fn stanza_loss(stanza: &HeaderStanza, encrypted_file: &str) -> String {
    let tag = stanza.tag();
    let argument = stanza.maybe_argument().unwrap_or_default();
    match tag {
        piv_recipient::STANZA_TAG => {
            format!("the card of the tag {argument} in {encrypted_file}")
        }
        X25519_TAG => format!("a recipient of X25519 in {encrypted_file}"),
        _ => format!("a recipient of {tag} in {encrypted_file}"),
    }
}

#[must_use]
pub fn recipient_coverage(
    stanzas: &[HeaderStanza],
    recipients: &[String],
    encrypted_file: &str,
) -> RecipientCoverage {
    let mut card_tags = Vec::new();
    let mut native_recipients = Vec::new();
    for recipient in recipients {
        match PivRecipient::try_from(recipient.as_str()) {
            Ok(card_recipient) => card_tags.push(card_recipient),
            Err(_) if recipient.parse::<x25519::Recipient>().is_ok() => {
                native_recipients.push(recipient.clone());
            }
            Err(_) => {}
        }
    }
    let mut native_candidates = native_recipients.into_iter();
    let mut coverage = RecipientCoverage::default();
    for stanza in stanzas {
        let maybe_recipient = match stanza.tag() {
            piv_recipient::STANZA_TAG => card_tags
                .iter()
                .find(|card_recipient| {
                    Some(card_recipient.tag().as_str()) == stanza.maybe_argument()
                })
                .map(|card_recipient| card_recipient.text().to_owned()),
            X25519_TAG => native_candidates.next(),
            _ => None,
        };
        match maybe_recipient {
            Some(recipient) if !coverage.recipients.contains(&recipient) => {
                coverage.recipients.push(recipient);
            }
            Some(_) => {}
            None => coverage.losses.push(stanza_loss(stanza, encrypted_file)),
        }
    }
    coverage
}

impl encryption::SecretEncryption for SecretEncryption {
    type Error = Error;

    fn encrypted_file(&self, path: &str) -> String {
        format!("{path}{ENCRYPTED_EXTENSION}")
    }

    fn try_encrypt_secret(
        &self,
        secret: &[u8],
        recipients: &[String],
        encrypted_file: &str,
    ) -> Result<(), Self::Error> {
        let content = try_encrypt_bytes(secret, recipients)?;
        let path = Path::new(encrypted_file);
        try_replace_file(path, &content)
    }

    fn try_derive_recipient(&self, sealing_key: &str) -> Result<String, Self::Error> {
        SealingIdentity::try_from(sealing_key)?.try_derive_recipient()
    }

    fn try_derive_identity(&self, sealing_key: &str) -> Result<String, Self::Error> {
        let identity = SealingIdentity::try_from(sealing_key)?;
        Ok(identity.text().to_owned())
    }

    fn try_read_recipient_coverage(
        &self,
        encrypted_file: &str,
        recipients: &[String],
    ) -> Result<RecipientCoverage, Self::Error> {
        let content = fs::read(encrypted_file)
            .map_err(|error| program_error(&format!("{encrypted_file}: {error}")))?;
        let stanzas = try_read_recipient_stanzas(&content)
            .map_err(|error| program_error(&format!("{encrypted_file}: {error}")))?;
        Ok(recipient_coverage(&stanzas, recipients, encrypted_file))
    }
}

#[cfg(test)]
mod tests {
    use std::io::Read as _;

    use age::Decryptor;
    use age::Identity;
    use age::armor::ArmoredReader;

    use super::*;
    use piv_recipient::tests::SECRET_SCALAR;
    use piv_recipient::tests::recipient_text;

    const AGE_IDENTITY: &str =
        "AGE-SECRET-KEY-1GQ9778VQXMMJVE8SK7J6VT8UJ4HDQAJUVSFCWCM02D8GEWQ72PVQ2Y5J33";
    const AGE_RECIPIENT: &str = "age1t7rxyev2z3rw82stdlrrepyc39nvn86l5078zqkf5uasdy86jp6svpy7pa";
    const SECOND_RECIPIENT: &str = "age1ql3z7hjy54pw3hyww5ayyfg7zqgvc7w3j2elw8zmrj2kg5sfn9aqmcac8p";
    const SECRET: &[u8] = b"machine key\x00\xff";

    fn decryption(content: &[u8], identity_text: &str) -> Result<Vec<u8>, String> {
        let identity = identity_text
            .parse::<x25519::Identity>()
            .map_err(str::to_owned)?;
        let reader = ArmoredReader::new(content);
        let decryptor = Decryptor::new(reader).map_err(|error| error.to_string())?;
        let identities = core::iter::once(&identity as &dyn Identity);
        let mut stream = decryptor
            .decrypt(identities)
            .map_err(|error| error.to_string())?;
        let mut plaintext = Vec::new();
        stream
            .read_to_end(&mut plaintext)
            .map_err(|error| error.to_string())?;
        Ok(plaintext)
    }

    fn sealed_file(recipients: &[String]) -> Result<Vec<u8>, String> {
        try_encrypt_bytes(SECRET, recipients).map_err(|error| error.to_string())
    }

    fn sealed_tags(recipients: &[String]) -> Result<Vec<String>, String> {
        let content = sealed_file(recipients)?;
        let stanzas = try_read_recipient_stanzas(&content).map_err(|error| error.to_string())?;
        Ok(stanzas
            .iter()
            .map(|stanza| stanza.tag().to_owned())
            .collect())
    }

    #[test]
    fn a_secret_of_bytes_decrypts_with_the_identity_of_its_recipient_of_x25519() {
        let recipients = vec![AGE_RECIPIENT.to_owned()];

        let content = sealed_file(&recipients);

        let plaintext = content.and_then(|content| decryption(&content, AGE_IDENTITY));
        assert_eq!(plaintext, Ok(SECRET.to_vec()));
    }

    #[test]
    fn a_secret_for_a_card_and_x25519_names_both_in_the_order_of_its_recipients() {
        let recipients = recipient_text(SECRET_SCALAR)
            .map(|card_recipient| vec![card_recipient, AGE_RECIPIENT.to_owned()]);

        let tags = recipients.and_then(|recipients| sealed_tags(&recipients));

        let expectation = vec![piv_recipient::STANZA_TAG.to_owned(), X25519_TAG.to_owned()];
        assert_eq!(tags, Ok(expectation));
    }

    #[test]
    fn a_text_that_is_no_recipient_encrypts_nothing() {
        let recipients = vec!["age1yubikey1broken".to_owned()];

        let content = sealed_file(&recipients);

        assert!(content.is_err());
    }

    fn coverage(stanza_lines: &[&str], recipients: &[String]) -> Result<RecipientCoverage, String> {
        let mut content = "age-encryption.org/v1\n".to_owned();
        for line in stanza_lines {
            content.push_str("-> ");
            content.push_str(line);
            content.push_str("\nYm9keQ\n");
        }
        content.push_str("--- bWFj\n");
        let stanzas =
            try_read_recipient_stanzas(content.as_bytes()).map_err(|error| error.to_string())?;
        Ok(recipient_coverage(&stanzas, recipients, "password.age"))
    }

    #[test]
    fn a_stanza_of_a_card_is_covered_by_the_recipient_of_its_tag() {
        let recipients = recipient_text(SECRET_SCALAR).map(|card_recipient| vec![card_recipient]);

        let outcome = recipients
            .clone()
            .and_then(|recipients| coverage(&["piv-p256 0oTwYg c2hhcmU"], &recipients));

        let expectation = recipients.map(|recipients| RecipientCoverage {
            recipients,
            losses: Vec::new(),
        });
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn a_stanza_of_a_card_without_its_recipient_is_a_loss() {
        let recipients = vec![AGE_RECIPIENT.to_owned()];

        let outcome = coverage(&["piv-p256 AAAAAA c2hhcmU"], &recipients);

        let expectation = RecipientCoverage {
            recipients: Vec::new(),
            losses: vec!["the card of the tag AAAAAA in password.age".to_owned()],
        };
        assert_eq!(outcome, Ok(expectation));
    }

    #[test]
    fn every_stanza_of_x25519_takes_one_requested_recipient_of_x25519() {
        let recipients = vec![AGE_RECIPIENT.to_owned(), SECOND_RECIPIENT.to_owned()];

        let outcome = coverage(&["X25519 c2hhcmU", "X25519 c2hhcmU"], &recipients);

        let expectation = RecipientCoverage {
            recipients,
            losses: Vec::new(),
        };
        assert_eq!(outcome, Ok(expectation));
    }

    #[test]
    fn a_stanza_of_x25519_beyond_the_requested_recipients_is_a_loss() {
        let recipients = vec![AGE_RECIPIENT.to_owned()];

        let outcome = coverage(&["X25519 c2hhcmU", "X25519 c2hhcmU"], &recipients);

        let expectation = RecipientCoverage {
            recipients,
            losses: vec!["a recipient of X25519 in password.age".to_owned()],
        };
        assert_eq!(outcome, Ok(expectation));
    }

    #[test]
    fn a_stanza_of_a_passphrase_is_a_loss() {
        let recipients = vec![AGE_RECIPIENT.to_owned()];

        let outcome = coverage(&["scrypt c2FsdA 18"], &recipients);

        let expectation = RecipientCoverage {
            recipients: Vec::new(),
            losses: vec!["a recipient of scrypt in password.age".to_owned()],
        };
        assert_eq!(outcome, Ok(expectation));
    }

    #[test]
    fn a_file_resealed_for_a_card_and_x25519_is_covered_by_both() {
        let recipients = recipient_text(SECRET_SCALAR)
            .map(|card_recipient| vec![card_recipient, AGE_RECIPIENT.to_owned()]);

        let outcome = recipients.clone().and_then(|recipients| {
            let content = sealed_file(&recipients)?;
            let stanzas =
                try_read_recipient_stanzas(&content).map_err(|error| error.to_string())?;
            Ok(recipient_coverage(&stanzas, &recipients, "password.age"))
        });

        let expectation = recipients.map(|recipients| RecipientCoverage {
            recipients,
            losses: Vec::new(),
        });
        assert_eq!(outcome, expectation);
    }

    const SEALING_KEY: &str = "4bfd9c4f69f84f09fcd8e9f4a6c1e5c10b2dd9f0b5f1a2ad2b5c8f1d7e3a9c01";

    fn sealing_outcome() -> Result<Vec<String>, String> {
        let encryption = SecretEncryption;
        let identity = encryption::SecretEncryption::try_derive_identity(&encryption, SEALING_KEY)
            .map_err(|error| error.to_string())?;
        let recipient =
            encryption::SecretEncryption::try_derive_recipient(&encryption, SEALING_KEY)
                .map_err(|error| error.to_string())?;
        let identity_recipient = identity
            .parse::<x25519::Identity>()
            .map_err(str::to_owned)?
            .to_public()
            .to_string();
        let recipients = vec![recipient.clone()];
        let content = sealed_file(&recipients)?;
        let plaintext = decryption(&content, &identity)?;
        Ok(vec![
            identity,
            recipient,
            identity_recipient,
            String::from_utf8_lossy(&plaintext).into_owned(),
        ])
    }

    #[test]
    fn the_identity_of_a_sealing_key_opens_what_its_recipient_of_the_sealing_seals() {
        let outcome = sealing_outcome();

        let identity_prefix = outcome.as_ref().map(|lines| {
            lines
                .first()
                .is_some_and(|line| line.starts_with("AGE-SECRET-KEY-1"))
        });
        let agreement = outcome.as_ref().map(|lines| {
            lines
                .get(1)
                .is_some_and(|recipient| Some(recipient) == lines.get(2))
        });
        let plaintext = outcome.as_ref().map(|lines| lines.get(3).cloned());
        assert_eq!(identity_prefix, Ok(true));
        assert_eq!(agreement, Ok(true));
        assert_eq!(
            plaintext,
            Ok(Some(String::from_utf8_lossy(SECRET).into_owned()))
        );
    }

    #[test]
    fn a_secret_path_names_its_encrypted_file_with_the_extension_of_age() {
        let encryption = SecretEncryption;

        let encrypted_file =
            encryption::SecretEncryption::encrypted_file(&encryption, "secrets/password");

        assert_eq!(encrypted_file, "secrets/password.age");
    }
}
