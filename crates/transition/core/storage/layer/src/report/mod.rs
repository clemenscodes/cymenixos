pub mod change;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

use change::Change;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Report {
    Present,
    Missing,
    Incomplete,
    Migration,
    Contradiction,
    Overwrite,
    Created,
    Completed,
    Grown,
    Migrated,
    Overwritten,
    Locked,
}

impl Layer for Report {
    type Layer = DomainLayer;
}

impl ValueObject for Report {}

impl core::fmt::Display for Report {
    fn fmt(&self, formatter: &mut core::fmt::Formatter<'_>) -> core::fmt::Result {
        let text = match self {
            Self::Present => "present",
            Self::Missing => "missing",
            Self::Incomplete => "incomplete",
            Self::Migration => "migration",
            Self::Contradiction => "contradiction",
            Self::Overwrite => "overwrite",
            Self::Created => "created",
            Self::Completed => "completed",
            Self::Grown => "grown",
            Self::Migrated => "migrated",
            Self::Overwritten => "overwritten",
            Self::Locked => "locked",
        };
        formatter.write_str(text)
    }
}

impl Report {
    #[must_use]
    pub fn change(self) -> Change {
        match self {
            Self::Present
            | Self::Missing
            | Self::Incomplete
            | Self::Migration
            | Self::Contradiction
            | Self::Overwrite
            | Self::Locked => Change::Sameness,
            Self::Created | Self::Completed | Self::Grown | Self::Migrated | Self::Overwritten => {
                Change::Alteration
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::string::ToString;

    #[test]
    fn a_report_reads_as_one_word_in_lower_case() {
        let reports = [Report::Present, Report::Overwritten, Report::Migration];

        let texts = reports.map(|report| report.to_string());

        assert_eq!(texts, ["present", "overwritten", "migration"]);
    }

    #[test]
    fn only_a_report_of_a_done_step_states_an_alteration() {
        let reports = [
            Report::Missing,
            Report::Created,
            Report::Contradiction,
            Report::Grown,
        ];

        let changes = reports.map(Report::change);

        let expectation = [
            Change::Sameness,
            Change::Alteration,
            Change::Sameness,
            Change::Alteration,
        ];
        assert_eq!(changes, expectation);
    }
}
