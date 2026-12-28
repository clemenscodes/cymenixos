use crate::port::remote_host::answer_absence::AnswerAbsence;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum ProbeOutcome<Answer> {
    Answer(Answer),
    Absence(AnswerAbsence),
}
