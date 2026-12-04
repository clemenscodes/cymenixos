use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;
use transition_core_storage_declaration::serial::Serial;
use transition_core_storage_layer::report::Report;

use crate::plan_entry::PlanEntry;
use crate::plan_verdict::PlanVerdict;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct StoragePlan {
    entries: Vec<PlanEntry>,
}

impl Layer for StoragePlan {
    type Layer = DomainLayer;
}

impl ValueObject for StoragePlan {}

impl FromIterator<PlanEntry> for StoragePlan {
    fn from_iter<EntriesType: IntoIterator<Item = PlanEntry>>(entry_sequence: EntriesType) -> Self {
        let entries = entry_sequence.into_iter().collect();
        Self { entries }
    }
}

impl StoragePlan {
    #[must_use]
    pub fn entries(&self) -> &[PlanEntry] {
        &self.entries
    }

    #[must_use]
    pub fn verdict(&self) -> PlanVerdict {
        let reports: Vec<Report> = self.entries.iter().map(PlanEntry::report).collect();
        if reports.contains(&Report::Contradiction) {
            return PlanVerdict::Contradiction;
        }
        if reports.contains(&Report::Locked) {
            return PlanVerdict::Lock;
        }
        if reports.contains(&Report::Migration) {
            return PlanVerdict::Migration;
        }
        let change_presence = reports.iter().any(|report| {
            matches!(
                report,
                Report::Missing | Report::Incomplete | Report::Overwrite
            )
        });
        if change_presence {
            PlanVerdict::Change
        } else {
            PlanVerdict::Agreement
        }
    }

    #[must_use]
    pub fn contradicting_serials(&self) -> Vec<Serial> {
        self.report_serials(Report::Contradiction)
    }

    #[must_use]
    pub fn overwritten_serials(&self) -> Vec<Serial> {
        self.report_serials(Report::Overwrite)
    }

    fn report_serials(&self, report: Report) -> Vec<Serial> {
        let mut serials: Vec<Serial> = Vec::new();
        for entry in &self.entries {
            let serial = entry.serial();
            if entry.report() == report && !serials.contains(serial) {
                serials.push(serial.clone());
            }
        }
        serials
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::plan_entry::parts::PlanEntryParts;
    use crate::subject::Subject;

    fn entry(subject: &str, serial: &str, report: Report) -> PlanEntry {
        let parts = PlanEntryParts {
            subject: Subject::from(subject),
            serial: Serial::from(serial),
            report,
        };
        PlanEntry::from(parts)
    }

    #[test]
    fn a_plan_of_present_layers_is_an_agreement() {
        let plan =
            StoragePlan::from_iter([entry("pool system disk target", "one", Report::Present)]);

        let verdict = plan.verdict();

        assert_eq!(verdict, PlanVerdict::Agreement);
    }

    #[test]
    fn a_missing_layer_or_a_planned_overwrite_is_a_change() {
        let missing =
            StoragePlan::from_iter([entry("file system system.root", "one", Report::Missing)]);
        let overwrite =
            StoragePlan::from_iter([entry("pool system disk target", "one", Report::Overwrite)]);

        let verdicts = [missing.verdict(), overwrite.verdict()];

        assert_eq!(verdicts, [PlanVerdict::Change, PlanVerdict::Change]);
    }

    #[test]
    fn a_contradiction_outranks_a_migration_and_a_migration_outranks_a_change() {
        let contradiction = StoragePlan::from_iter([
            entry("pool system disk target", "one", Report::Migration),
            entry("pool spare disk spare", "two", Report::Contradiction),
        ]);
        let migration = StoragePlan::from_iter([
            entry("pool system disk target", "one", Report::Missing),
            entry("pool spare disk spare", "two", Report::Migration),
        ]);

        let verdicts = [contradiction.verdict(), migration.verdict()];

        assert_eq!(
            verdicts,
            [PlanVerdict::Contradiction, PlanVerdict::Migration]
        );
    }

    #[test]
    fn a_locked_layer_outranks_a_migration() {
        let plan = StoragePlan::from_iter([
            entry("unlocking system.vault", "one", Report::Locked),
            entry("pool spare disk spare", "two", Report::Migration),
        ]);

        let verdict = plan.verdict();

        assert_eq!(verdict, PlanVerdict::Lock);
    }

    #[test]
    fn the_plan_names_every_contradicting_disk_once_in_the_order_of_the_walk() {
        let plan = StoragePlan::from_iter([
            entry("pool spare disk spare", "two", Report::Contradiction),
            entry("file system spare.archive", "two", Report::Contradiction),
            entry("pool system disk target", "one", Report::Contradiction),
            entry("file system system.root", "one", Report::Present),
        ]);

        let serials = plan.contradicting_serials();

        assert_eq!(serials, vec![Serial::from("two"), Serial::from("one")]);
    }

    #[test]
    fn the_plan_names_every_disk_it_overwrites_with_consent() {
        let plan = StoragePlan::from_iter([
            entry("pool system disk target", "one", Report::Overwrite),
            entry("file system system.root", "one", Report::Missing),
        ]);

        let serials = plan.overwritten_serials();

        assert_eq!(serials, vec![Serial::from("one")]);
    }
}
