use crate::port::activity_log::ActivityLog;
use crate::port::source::passphrase::PassphraseSource;

const REPETITION_PROMPT: &str = "Enter the passphrase again.";
const DIFFERENCE_PROMPT: &str = "The two passphrases differed. Enter the passphrase again.";
const DIFFERENCE_NOTE: &str = "cymenixos: the two passphrases differ; it asks again";

pub fn try_choose_passphrase<Source: PassphraseSource>(
    passphrase_source: &Source,
    activity_log: &impl ActivityLog,
    prompt: &str,
) -> Result<String, Source::Error> {
    let mut repetition_prompt = REPETITION_PROMPT;
    loop {
        let passphrase = passphrase_source.try_read_passphrase(prompt)?;
        let repetition = passphrase_source.try_read_repetition(repetition_prompt)?;
        if passphrase == repetition {
            return Ok(passphrase);
        }
        activity_log.record(DIFFERENCE_NOTE);
        repetition_prompt = DIFFERENCE_PROMPT;
    }
}

#[cfg(test)]
mod tests {
    use std::sync::Mutex;

    use super::*;
    use crate::fixture::activity_log::ActivityLogFixture;
    use crate::fixture::error::FixtureError;

    struct TypedPassphrases {
        remainder: Mutex<Vec<&'static str>>,
        prompts: Mutex<Vec<String>>,
    }

    impl TypedPassphrases {
        fn try_answer(&self, prompt: &str) -> Result<String, FixtureError> {
            if let Ok(mut prompts) = self.prompts.lock() {
                prompts.push(prompt.to_owned());
            }
            self.remainder
                .lock()
                .ok()
                .and_then(|mut remainder| remainder.pop())
                .map(str::to_owned)
                .ok_or_else(|| FixtureError::from("no passphrase typed".to_owned()))
        }
    }

    impl PassphraseSource for TypedPassphrases {
        type Error = FixtureError;

        fn try_read_passphrase(&self, prompt: &str) -> Result<String, Self::Error> {
            self.try_answer(prompt)
        }

        fn try_read_repetition(&self, prompt: &str) -> Result<String, Self::Error> {
            self.try_answer(prompt)
        }

        fn stop_requests(&self) {}
    }

    #[test]
    fn a_passphrase_is_asked_until_its_repetition_equals_it() {
        let source = TypedPassphrases {
            remainder: Mutex::new(vec!["third", "third", "second", "first"]),
            prompts: Mutex::default(),
        };
        let activity_log = ActivityLogFixture::default();

        let passphrase = try_choose_passphrase(&source, &activity_log, "New passphrase.");

        let prompts = source.prompts.lock().map(|prompts| prompts.clone());
        assert_eq!(passphrase, Ok("third".to_owned()));
        assert_eq!(
            prompts.unwrap_or_default(),
            [
                "New passphrase.",
                REPETITION_PROMPT,
                "New passphrase.",
                DIFFERENCE_PROMPT
            ]
        );
        assert_eq!(activity_log.lines(), [DIFFERENCE_NOTE]);
    }
}
