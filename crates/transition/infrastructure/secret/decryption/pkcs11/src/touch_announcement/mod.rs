use core::cell::Cell;

use transition_application::card::race_decision::RaceDecision;
use transition_application::port::secret::decryption::token_location::TokenLocation;

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct TouchAnnouncement {
    line: String,
    decision: Cell<RaceDecision>,
}

impl From<&str> for TouchAnnouncement {
    fn from(line: &str) -> Self {
        Self {
            line: line.to_owned(),
            decision: Cell::new(RaceDecision::Open),
        }
    }
}

impl TouchAnnouncement {
    #[must_use]
    pub fn maybe_line(&self) -> Option<String> {
        match self.decision.replace(RaceDecision::Closed) {
            RaceDecision::Open => Some(self.line.clone()),
            RaceDecision::Closed => None,
        }
    }
}

#[must_use]
pub fn touch_line(location: &TokenLocation, subject: &str) -> String {
    format!("cymenixos: PIV of {location}: touch for {subject}")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_card_asks_for_its_touch_once_however_many_files_it_opens() {
        let line = touch_line(&TokenLocation::Here, "the reseal of 27 files");
        let announcement = TouchAnnouncement::from(line.as_str());

        let lines: Vec<Option<String>> = (0..27).map(|_| announcement.maybe_line()).collect();

        let announced: Vec<String> = lines.into_iter().flatten().collect();
        assert_eq!(
            announced,
            vec!["cymenixos: PIV of the card here: touch for the reseal of 27 files".to_owned()]
        );
    }

    #[test]
    fn the_request_for_a_touch_names_the_card_and_the_purpose_alone() {
        let location = TokenLocation::Here;

        let line = touch_line(&location, "the passphrase of the disks of oro");

        assert_eq!(
            line,
            "cymenixos: PIV of the card here: touch for the passphrase of the disks of oro"
        );
    }
}
