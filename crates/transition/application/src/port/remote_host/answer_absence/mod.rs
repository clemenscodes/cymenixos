use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct AnswerAbsence {
    pub program: String,
    pub report: String,
}

impl fmt::Display for AnswerAbsence {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let Self { program, report } = self;
        write!(formatter, "{program}: {report}")
    }
}
