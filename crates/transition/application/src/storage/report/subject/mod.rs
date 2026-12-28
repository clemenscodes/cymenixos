use core::fmt;

use transition_core_storage_report::subject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Subject {
    subject: subject::Subject,
}

impl From<&str> for Subject {
    fn from(text: &str) -> Self {
        let subject = subject::Subject::from(text);
        Self { subject }
    }
}

impl From<String> for Subject {
    fn from(text: String) -> Self {
        let subject = subject::Subject::from(text);
        Self { subject }
    }
}

impl Subject {
    #[must_use]
    pub fn text(&self) -> &str {
        self.subject.text()
    }
}

impl fmt::Display for Subject {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.subject.fmt(formatter)
    }
}

impl From<Subject> for subject::Subject {
    fn from(value: Subject) -> Self {
        value.subject
    }
}

impl From<subject::Subject> for Subject {
    fn from(subject: subject::Subject) -> Self {
        Self { subject }
    }
}
