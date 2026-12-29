pub mod parts;

use crate::Error;
use crate::current::generation::CurrentGeneration;
use crate::port::state_store::StateStore;
use crate::port::storage::declaration_source::DeclarationSource;
use crate::port::storage::layer_tool::LayerTool;
use crate::storage::composition::StorageComposition;
use crate::storage::declaration::enrollment::Enrollment;
use parts::KeyAdmissionParts;

pub struct KeyAdmission<C: StorageComposition> {
    state_store: C::StateStore,
    declaration_source: C::DeclarationSource,
    layer_tool: C::LayerTool,
}

impl<C: StorageComposition> From<KeyAdmissionParts<C>> for KeyAdmission<C> {
    fn from(parts: KeyAdmissionParts<C>) -> Self {
        let KeyAdmissionParts {
            state_store,
            declaration_source,
            layer_tool,
        } = parts;
        Self {
            state_store,
            declaration_source,
            layer_tool,
        }
    }
}

fn admission_error(description: &impl ToString) -> Error {
    Error::Unlock {
        description: description.to_string(),
    }
}

const FLAVOR_SEPARATOR: &str = "/flavors/";

fn machine_generation(current_generation: &str) -> &str {
    current_generation
        .split_once(FLAVOR_SEPARATOR)
        .map_or(current_generation, |(machine, _)| machine)
}

impl<C: StorageComposition> KeyAdmission<C> {
    fn try_read_enrollment(&self) -> Result<Enrollment, Error> {
        let current_generation = self
            .state_store
            .try_read_current_generation()
            .map_err(|error| admission_error(&error))?;
        let CurrentGeneration::Presence { path } = current_generation else {
            return Err(admission_error(&"the machine has no current generation"));
        };
        let declaration = self
            .declaration_source
            .try_read_declaration(machine_generation(&path))
            .map_err(|error| admission_error(&error))?;
        declaration
            .maybe_unlocking()
            .and_then(|unlocking| unlocking.maybe_enrollment())
            .cloned()
            .ok_or_else(|| admission_error(&"the unlocking of the machine enrolls no card"))
    }

    pub fn try_admit(&self) -> Result<(), Error> {
        let enrollment = self.try_read_enrollment()?;
        self.layer_tool
            .try_run_tool(enrollment.addition(), &[])
            .map_err(|error| admission_error(&error))
    }

    pub fn try_remove(&self) -> Result<(), Error> {
        let enrollment = self.try_read_enrollment()?;
        self.layer_tool
            .try_run_tool(enrollment.removal(), &[])
            .map_err(|error| admission_error(&error))
    }
}

#[cfg(test)]
mod tests {
    use core::cell::RefCell;
    use std::rc::Rc;

    use super::*;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::state_store::StateStoreFixture;
    use crate::fixture::storage::declaration_factory::declaration_factory;
    use crate::fixture::storage::declaration_factory::enrolled_declaration_factory;
    use crate::fixture::storage::journal::StorageJournal;
    use crate::fixture::storage::storage_fake::StorageFake;
    use crate::fixture::storage::storage_fake::StorageFakeParts;
    use crate::fixture::storage::world::StorageWorld;
    use crate::storage::declaration::Declaration;
    use crate::storage::declaration::enrollment::parts::EnrollmentParts;
    use crate::storage::declaration::tool::Tool;

    const ADDITION: &str = "/nix/store/a-luks-addition/bin/luks-addition";
    const REMOVAL: &str = "/nix/store/a-luks-removal/bin/luks-removal";

    fn admission_factory(
        declaration: &Declaration,
        journal: &Rc<RefCell<StorageJournal>>,
    ) -> KeyAdmission<CompositionFixture> {
        let state_store = StateStoreFixture::default();
        state_store.insert_current_generation("/nix/store/a-generation/flavors/console");
        let storage = || {
            StorageFake::from(StorageFakeParts {
                declaration: declaration.clone(),
                table: None,
                world: Rc::new(StorageWorld::default()),
                journal: Rc::clone(journal),
            })
        };
        KeyAdmission::from(KeyAdmissionParts {
            state_store,
            declaration_source: storage(),
            layer_tool: storage(),
        })
    }

    fn enrollment_factory() -> Enrollment {
        Enrollment::from(EnrollmentParts {
            cards: Vec::new(),
            passphrase: None,
            firmware: None,
            addition: Tool::from(ADDITION),
            removal: Tool::from(REMOVAL),
        })
    }

    #[test]
    fn an_admission_runs_the_addition_of_the_current_generation() {
        let journal = Rc::new(RefCell::new(StorageJournal::default()));
        let admission = admission_factory(
            &enrolled_declaration_factory(enrollment_factory()),
            &journal,
        );

        let outcome = admission.try_admit();

        assert_eq!(outcome, Ok(()));
        assert_eq!(journal.borrow().runs, vec![format!("{ADDITION} ")]);
    }

    #[test]
    fn a_removal_runs_the_removal_of_the_current_generation() {
        let journal = Rc::new(RefCell::new(StorageJournal::default()));
        let declaration = enrolled_declaration_factory(enrollment_factory());
        let admission = admission_factory(&declaration, &journal);

        let outcome = admission.try_remove();

        assert_eq!(outcome, Ok(()));
        assert_eq!(journal.borrow().runs, vec![format!("{REMOVAL} ")]);
    }

    #[test]
    fn the_declaration_is_in_the_generation_of_the_running_flavor() {
        assert_eq!(
            machine_generation("/nix/store/a-generation/flavors/desktop"),
            "/nix/store/a-generation"
        );
        assert_eq!(
            machine_generation("/nix/store/a-generation"),
            "/nix/store/a-generation"
        );
    }

    #[test]
    fn a_machine_that_enrolls_no_card_runs_nothing() {
        let journal = Rc::new(RefCell::new(StorageJournal::default()));
        let admission = admission_factory(&declaration_factory(), &journal);

        let outcome = admission.try_admit();

        assert!(outcome.is_err());
        assert_eq!(journal.borrow().runs, Vec::<String>::new());
    }
}
