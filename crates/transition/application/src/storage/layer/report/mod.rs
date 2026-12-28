pub mod change;

use transition_core_storage_layer::report;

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

impl From<Report> for report::Report {
    fn from(report: Report) -> Self {
        match report {
            Report::Present => Self::Present,
            Report::Missing => Self::Missing,
            Report::Incomplete => Self::Incomplete,
            Report::Migration => Self::Migration,
            Report::Contradiction => Self::Contradiction,
            Report::Overwrite => Self::Overwrite,
            Report::Created => Self::Created,
            Report::Completed => Self::Completed,
            Report::Grown => Self::Grown,
            Report::Migrated => Self::Migrated,
            Report::Overwritten => Self::Overwritten,
            Report::Locked => Self::Locked,
        }
    }
}

impl From<report::Report> for Report {
    fn from(report: report::Report) -> Self {
        match report {
            report::Report::Present => Self::Present,
            report::Report::Missing => Self::Missing,
            report::Report::Incomplete => Self::Incomplete,
            report::Report::Migration => Self::Migration,
            report::Report::Contradiction => Self::Contradiction,
            report::Report::Overwrite => Self::Overwrite,
            report::Report::Created => Self::Created,
            report::Report::Completed => Self::Completed,
            report::Report::Grown => Self::Grown,
            report::Report::Migrated => Self::Migrated,
            report::Report::Overwritten => Self::Overwritten,
            report::Report::Locked => Self::Locked,
        }
    }
}
