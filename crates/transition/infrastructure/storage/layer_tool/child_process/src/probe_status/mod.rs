use transition_application::storage::layer::finding::Finding;

const STATUS_CODES: [i32; 5] = [0, 4, 5, 6, 7];
const FINDINGS: [Finding; 5] = [
    Finding::Presence,
    Finding::Absence,
    Finding::Contradiction,
    Finding::Incompleteness,
    Finding::Migration,
];

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct ProbeStatus {
    code: i32,
}

impl From<i32> for ProbeStatus {
    fn from(code: i32) -> Self {
        Self { code }
    }
}

impl ProbeStatus {
    pub fn maybe_finding(self) -> Option<Finding> {
        STATUS_CODES
            .iter()
            .position(|status_code| *status_code == self.code)
            .and_then(|index| FINDINGS.get(index).copied())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn every_status_of_the_probe_protocol_is_its_finding() {
        let statuses = [0, 4, 5, 6, 7].map(ProbeStatus::from);

        let findings = statuses.map(ProbeStatus::maybe_finding);

        let expectation = [
            Some(Finding::Presence),
            Some(Finding::Absence),
            Some(Finding::Contradiction),
            Some(Finding::Incompleteness),
            Some(Finding::Migration),
        ];
        assert_eq!(findings, expectation);
    }

    #[test]
    fn a_status_outside_the_protocol_is_no_finding() {
        let statuses = [1, 2, 3, 8, 127].map(ProbeStatus::from);

        let findings = statuses.map(ProbeStatus::maybe_finding);

        assert_eq!(findings, [None, None, None, None, None]);
    }
}
