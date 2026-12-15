use core::cell::RefCell;
use std::collections::BTreeMap;

use crate::fixture::error::FixtureError;
use crate::fixture::error::absence_error;
use crate::port::program_runner::ProgramRunner;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct ProgramRunnerFixture {
    programs: RefCell<Vec<String>>,
    error_program_names: RefCell<Vec<String>>,
    outputs: RefCell<BTreeMap<String, Vec<u8>>>,
}

impl ProgramRunnerFixture {
    pub fn programs(&self) -> Vec<String> {
        self.programs.borrow().clone()
    }

    pub fn insert_error_program_name(&self, program_name: &str) {
        let owned_program_name = program_name.to_owned();
        self.error_program_names
            .borrow_mut()
            .push(owned_program_name);
    }

    pub fn clear_error_program_names(&self) {
        self.error_program_names.borrow_mut().clear();
    }

    pub fn insert_output(&self, path: &str, output: &[u8]) {
        self.outputs
            .borrow_mut()
            .insert(path.to_owned(), output.to_vec());
    }

    fn try_record_program(&self, path: &str, arguments: &[String]) -> Result<(), FixtureError> {
        let mut words = vec![path.to_owned()];
        words.extend_from_slice(arguments);
        let program = words.join(" ");
        self.programs.borrow_mut().push(program);
        let error_program_names = self.error_program_names.borrow();
        let error_presence = error_program_names
            .iter()
            .any(|program_name| path.ends_with(&format!("/{program_name}")));
        if error_presence {
            let description = format!("{path} failed");
            return Err(FixtureError::from(description));
        }
        Ok(())
    }
}

impl ProgramRunner for ProgramRunnerFixture {
    type Error = FixtureError;

    fn try_complete_program(&self, path: &str, arguments: &[String]) -> Result<(), Self::Error> {
        self.try_record_program(path, arguments)
    }

    fn try_replace_program(&self, path: &str, arguments: &[String]) -> Self::Error {
        match self.try_record_program(path, arguments) {
            Ok(()) => absence_error(path),
            Err(error) => error,
        }
    }

    fn try_read_program_output(
        &self,
        path: &str,
        arguments: &[String],
    ) -> Result<Vec<u8>, Self::Error> {
        self.try_record_program(path, arguments)?;
        Ok(self.outputs.borrow().get(path).cloned().unwrap_or_default())
    }
}
