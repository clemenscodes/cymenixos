pub mod parts;

use transition_core_entry::content::Content;
use transition_core_entry::entry::Entry;
use transition_core_entry::entry::parts::EntryParts;
use transition_core_entry::presence::Presence;

use crate::Error;
use crate::composition::Composition;
use crate::current::home::CurrentHome;
use crate::error::file_system_error;
use crate::port::file_system::FileSystem;
use crate::port::package_store::PackageStore;
use crate::port::program_runner::ProgramRunner;
use crate::synchronizer::record_path;
use parts::HomeTransitionParts;

const HOME_NAME: &str = "home";
const PROFILE_NAME: &str = "homes";
const MACHINE_HOME_NAME: &str = "machine_home";
const CURRENT_HOME_NAME: &str = "current_home";
const ACTIVATION_NAME: &str = "activation";
const LINK_PREFIX: &str = "home-";
const LINK_SUFFIX: &str = "-link";
const PREDECESSOR_SUFFIX: &str = "-predecessor";

pub struct HomeTransition<C: Composition> {
    file_system: C::FileSystem,
    package_store: C::PackageStore,
    program_runner: C::ProgramRunner,
}

impl<C: Composition> From<HomeTransitionParts<C>> for HomeTransition<C> {
    fn from(parts: HomeTransitionParts<C>) -> Self {
        let HomeTransitionParts {
            file_system,
            package_store,
            program_runner,
        } = parts;
        Self {
            file_system,
            package_store,
            program_runner,
        }
    }
}

fn compose_link_name(ordinal: u64) -> String {
    format!("{LINK_PREFIX}{ordinal}{LINK_SUFFIX}")
}

fn compose_predecessor_name(ordinal: u64) -> String {
    format!("{LINK_PREFIX}{ordinal}{PREDECESSOR_SUFFIX}")
}

fn try_parse_ordinal(path: &str, name: &str) -> Result<u64, Error> {
    let maybe_ordinal_text = name
        .strip_prefix(LINK_PREFIX)
        .and_then(|remainder| remainder.strip_suffix(LINK_SUFFIX));
    let Some(ordinal_text) = maybe_ordinal_text else {
        let description = format!("{name}: no home generation link");
        return Err(file_system_error(path, &description));
    };
    ordinal_text.parse::<u64>().map_err(|source| {
        let description = format!("link {name}: no ordinal: {source}");
        file_system_error(path, &description)
    })
}

impl<C: Composition> HomeTransition<C> {
    pub fn try_activate_home(
        &self,
        machine_home: &str,
        state_directory: &str,
    ) -> Result<String, Error> {
        let profile_directory = record_path(state_directory, PROFILE_NAME);
        let machine_home_path = record_path(&profile_directory, MACHINE_HOME_NAME);
        self.try_place_link(&machine_home_path, machine_home)?;
        let current_home = self.try_read_current_home(&profile_directory)?;
        let generation = match current_home {
            CurrentHome::Machine => machine_home.to_owned(),
            CurrentHome::Profile { ordinal } => {
                self.try_read_profile_generation(&profile_directory, ordinal)?
            }
        };
        self.try_place_home(&generation, state_directory)?;
        Ok(generation)
    }

    pub fn try_switch_home(
        &self,
        store_path: &str,
        state_directory: &str,
    ) -> Result<String, Error> {
        let profile_directory = record_path(state_directory, PROFILE_NAME);
        let current_home = self.try_read_current_home(&profile_directory)?;
        let ordinals = self.try_read_ordinals(&profile_directory)?;
        let next_ordinal = ordinals.last().map_or(1, |ordinal| ordinal + 1);
        let link_name = compose_link_name(next_ordinal);
        let root = record_path(&profile_directory, &link_name);
        let generation = self
            .package_store
            .try_realise_generation(store_path, &root)
            .map_err(|error| Error::PackageStore {
                store_path: store_path.to_owned(),
                description: error.to_string(),
            })?;
        self.try_place_home(&generation, state_directory)?;
        let predecessor_name = match current_home {
            CurrentHome::Machine => MACHINE_HOME_NAME.to_owned(),
            CurrentHome::Profile { ordinal } => compose_link_name(ordinal),
        };
        let predecessor_path =
            record_path(&profile_directory, &compose_predecessor_name(next_ordinal));
        self.try_place_link(&predecessor_path, &predecessor_name)?;
        let current_home_path = record_path(&profile_directory, CURRENT_HOME_NAME);
        self.try_place_link(&current_home_path, &link_name)?;
        Ok(generation)
    }

    pub fn try_roll_back_home(&self, state_directory: &str) -> Result<String, Error> {
        let profile_directory = record_path(state_directory, PROFILE_NAME);
        let current_home = self.try_read_current_home(&profile_directory)?;
        let current_ordinal = match current_home {
            CurrentHome::Machine => return Err(Error::PreviousHomeAbsence),
            CurrentHome::Profile { ordinal } => ordinal,
        };
        let predecessor_path = record_path(
            &profile_directory,
            &compose_predecessor_name(current_ordinal),
        );
        let maybe_previous_ordinal = match self.try_read_presence(&predecessor_path)? {
            Presence::Link { target } if target == MACHINE_HOME_NAME => None,
            Presence::Link { target } => Some(try_parse_ordinal(&predecessor_path, &target)?),
            Presence::Absence | Presence::Entry => {
                let ordinals = self.try_read_ordinals(&profile_directory)?;
                ordinals
                    .into_iter()
                    .filter(|ordinal| *ordinal < current_ordinal)
                    .max()
            }
        };
        let current_home_path = record_path(&profile_directory, CURRENT_HOME_NAME);
        if let Some(previous_ordinal) = maybe_previous_ordinal {
            let generation =
                self.try_read_profile_generation(&profile_directory, previous_ordinal)?;
            self.try_place_home(&generation, state_directory)?;
            let link_name = compose_link_name(previous_ordinal);
            self.try_place_link(&current_home_path, &link_name)?;
            return Ok(generation);
        }
        let machine_home_path = record_path(&profile_directory, MACHINE_HOME_NAME);
        let generation = self.try_read_link_target(&machine_home_path)?;
        self.try_place_home(&generation, state_directory)?;
        self.file_system
            .try_remove_entry(&current_home_path)
            .map_err(|error| file_system_error(&current_home_path, &error))?;
        Ok(generation)
    }

    pub fn try_read_home_ordinal(&self, state_directory: &str) -> Result<Option<u64>, Error> {
        let profile_directory = record_path(state_directory, PROFILE_NAME);
        match self.try_read_current_home(&profile_directory)? {
            CurrentHome::Machine => Ok(None),
            CurrentHome::Profile { ordinal } => Ok(Some(ordinal)),
        }
    }

    fn try_place_home(&self, generation: &str, state_directory: &str) -> Result<(), Error> {
        let program_path = record_path(generation, ACTIVATION_NAME);
        let arguments = Vec::new();
        self.program_runner
            .try_complete_program(&program_path, &arguments)
            .map_err(|error| Error::Program {
                path: program_path.clone(),
                description: error.to_string(),
            })?;
        let home_path = record_path(state_directory, HOME_NAME);
        self.try_place_link(&home_path, generation)
    }

    fn try_place_link(&self, path: &str, target: &str) -> Result<(), Error> {
        let content = Content::Link {
            target: target.to_owned(),
        };
        let parts = EntryParts {
            path: path.to_owned(),
            content,
        };
        let entry = Entry::from(parts);
        self.file_system
            .try_place_entry(&entry)
            .map_err(|error| file_system_error(path, &error))
    }

    fn try_read_presence(&self, path: &str) -> Result<Presence, Error> {
        self.file_system
            .try_read_presence(path)
            .map_err(|error| file_system_error(path, &error))
    }

    fn try_read_link_target(&self, path: &str) -> Result<String, Error> {
        let presence = self.try_read_presence(path)?;
        match presence {
            Presence::Link { target } => Ok(target),
            Presence::Absence | Presence::Entry => Err(Error::HomeAbsence {
                path: path.to_owned(),
            }),
        }
    }

    fn try_read_profile_generation(
        &self,
        profile_directory: &str,
        ordinal: u64,
    ) -> Result<String, Error> {
        let link_name = compose_link_name(ordinal);
        let link_path = record_path(profile_directory, &link_name);
        self.try_read_link_target(&link_path)
    }

    fn try_read_current_home(&self, profile_directory: &str) -> Result<CurrentHome, Error> {
        let current_home_path = record_path(profile_directory, CURRENT_HOME_NAME);
        let presence = self.try_read_presence(&current_home_path)?;
        match presence {
            Presence::Absence => Ok(CurrentHome::Machine),
            Presence::Link { target } => {
                let ordinal = try_parse_ordinal(&current_home_path, &target)?;
                Ok(CurrentHome::Profile { ordinal })
            }
            Presence::Entry => Err(Error::HomeAbsence {
                path: current_home_path,
            }),
        }
    }

    fn try_read_ordinals(&self, profile_directory: &str) -> Result<Vec<u64>, Error> {
        let presence = self.try_read_presence(profile_directory)?;
        let names = match presence {
            Presence::Absence => Vec::new(),
            Presence::Link { .. } | Presence::Entry => self
                .file_system
                .try_read_entry_names(profile_directory)
                .map_err(|error| file_system_error(profile_directory, &error))?,
        };
        let mut ordinals = Vec::new();
        for name in names {
            let link_form = name.starts_with(LINK_PREFIX) && name.ends_with(LINK_SUFFIX);
            if link_form {
                let ordinal = try_parse_ordinal(profile_directory, &name)?;
                ordinals.push(ordinal);
            }
        }
        ordinals.sort_unstable();
        Ok(ordinals)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::file_system::FileSystemFixture;
    use crate::fixture::package_store::PackageStoreFixture;
    use crate::fixture::program_runner::ProgramRunnerFixture;

    const STATE_DIRECTORY: &str = "/home/alice/.local/state/cymenixos";
    const PROFILE_DIRECTORY: &str = "/home/alice/.local/state/cymenixos/homes";
    const HOME_LINK: &str = "/home/alice/.local/state/cymenixos/home";
    const MACHINE_HOME_LINK: &str = "/home/alice/.local/state/cymenixos/homes/machine_home";
    const CURRENT_HOME_LINK: &str = "/home/alice/.local/state/cymenixos/homes/current_home";
    const FIRST_LINK: &str = "/home/alice/.local/state/cymenixos/homes/home-1-link";
    const SECOND_LINK: &str = "/home/alice/.local/state/cymenixos/homes/home-2-link";
    const MACHINE_HOME: &str = "/nix/store/a-home-alice";
    const FIRST_HOME: &str = "/nix/store/b-home-alice";
    const SECOND_HOME: &str = "/nix/store/c-home-alice";
    const SECOND_STORE_PATH: &str = "/nix/store/c-home-alice.drv";

    mod home_fixture {
        use super::*;

        pub fn transition_factory(
            file_system: FileSystemFixture,
            package_store: PackageStoreFixture,
        ) -> HomeTransition<CompositionFixture> {
            let parts = HomeTransitionParts {
                file_system,
                package_store,
                program_runner: ProgramRunnerFixture::default(),
            };
            HomeTransition::from(parts)
        }

        pub fn profile_factory() -> FileSystemFixture {
            let file_system = FileSystemFixture::default();
            file_system.insert_entry(fixture::directory_factory(PROFILE_DIRECTORY));
            file_system.insert_entry_names(
                PROFILE_DIRECTORY,
                &["current_home", "home-1-link", "machine_home"],
            );
            file_system.insert_entry(fixture::link_factory(MACHINE_HOME_LINK, MACHINE_HOME));
            file_system.insert_entry(fixture::link_factory(FIRST_LINK, FIRST_HOME));
            file_system.insert_entry(fixture::link_factory(CURRENT_HOME_LINK, "home-1-link"));
            file_system
        }
    }

    #[test]
    fn an_activation_without_a_generation_of_the_account_places_the_home_of_the_machine() {
        let file_system = FileSystemFixture::default();
        let package_store = PackageStoreFixture::default();
        let transition = home_fixture::transition_factory(file_system, package_store);

        let outcome = transition.try_activate_home(MACHINE_HOME, STATE_DIRECTORY);

        assert_eq!(outcome, Ok(MACHINE_HOME.to_owned()));
        assert_eq!(
            transition.program_runner.programs(),
            vec!["/nix/store/a-home-alice/activation".to_owned()]
        );
        assert_eq!(
            transition.file_system.operations(),
            vec![
                format!("place {MACHINE_HOME_LINK}"),
                format!("place {HOME_LINK}")
            ]
        );
    }

    #[test]
    fn an_activation_keeps_the_generation_the_account_switched_to() {
        let file_system = home_fixture::profile_factory();
        let package_store = PackageStoreFixture::default();
        let transition = home_fixture::transition_factory(file_system, package_store);

        let outcome = transition.try_activate_home(MACHINE_HOME, STATE_DIRECTORY);

        assert_eq!(outcome, Ok(FIRST_HOME.to_owned()));
        assert_eq!(
            transition.program_runner.programs(),
            vec!["/nix/store/b-home-alice/activation".to_owned()]
        );
    }

    #[test]
    fn a_switch_builds_the_home_through_the_package_store_and_makes_it_current() {
        let file_system = home_fixture::profile_factory();
        let mut package_store = PackageStoreFixture::default();
        package_store.insert_generation(SECOND_STORE_PATH, SECOND_HOME);
        let transition = home_fixture::transition_factory(file_system, package_store);

        let outcome = transition.try_switch_home(SECOND_STORE_PATH, STATE_DIRECTORY);

        let entries = transition.file_system.entries();
        assert_eq!(outcome, Ok(SECOND_HOME.to_owned()));
        assert_eq!(
            transition.package_store.roots(),
            vec![format!("{SECOND_LINK} {SECOND_HOME}")]
        );
        assert_eq!(
            transition.program_runner.programs(),
            vec!["/nix/store/c-home-alice/activation".to_owned()]
        );
        assert_eq!(
            entries.get(CURRENT_HOME_LINK),
            Some(&fixture::link_factory(CURRENT_HOME_LINK, "home-2-link"))
        );
        assert_eq!(
            entries.get(HOME_LINK),
            Some(&fixture::link_factory(HOME_LINK, SECOND_HOME))
        );
    }

    #[test]
    fn a_first_switch_roots_the_home_as_the_first_generation_of_the_profile() {
        let file_system = FileSystemFixture::default();
        let mut package_store = PackageStoreFixture::default();
        package_store.insert_generation(SECOND_STORE_PATH, SECOND_HOME);
        let transition = home_fixture::transition_factory(file_system, package_store);

        let outcome = transition.try_switch_home(SECOND_STORE_PATH, STATE_DIRECTORY);

        assert_eq!(outcome, Ok(SECOND_HOME.to_owned()));
        assert_eq!(
            transition.package_store.roots(),
            vec![format!("{FIRST_LINK} {SECOND_HOME}")]
        );
    }

    #[test]
    fn a_roll_back_returns_to_the_generation_before_the_current_one() {
        let file_system = home_fixture::profile_factory();
        file_system.insert_entry_names(
            PROFILE_DIRECTORY,
            &["current_home", "home-1-link", "home-2-link", "machine_home"],
        );
        file_system.insert_entry(fixture::link_factory(SECOND_LINK, SECOND_HOME));
        file_system.insert_entry(fixture::link_factory(CURRENT_HOME_LINK, "home-2-link"));
        let package_store = PackageStoreFixture::default();
        let transition = home_fixture::transition_factory(file_system, package_store);

        let outcome = transition.try_roll_back_home(STATE_DIRECTORY);

        let entries = transition.file_system.entries();
        assert_eq!(outcome, Ok(FIRST_HOME.to_owned()));
        assert_eq!(
            entries.get(CURRENT_HOME_LINK),
            Some(&fixture::link_factory(CURRENT_HOME_LINK, "home-1-link"))
        );
        assert_eq!(
            entries.get(HOME_LINK),
            Some(&fixture::link_factory(HOME_LINK, FIRST_HOME))
        );
    }

    #[test]
    fn a_roll_back_from_the_first_generation_returns_to_the_home_of_the_machine() {
        let file_system = home_fixture::profile_factory();
        let package_store = PackageStoreFixture::default();
        let transition = home_fixture::transition_factory(file_system, package_store);

        let outcome = transition.try_roll_back_home(STATE_DIRECTORY);

        let entries = transition.file_system.entries();
        assert_eq!(outcome, Ok(MACHINE_HOME.to_owned()));
        assert_eq!(
            transition.program_runner.programs(),
            vec!["/nix/store/a-home-alice/activation".to_owned()]
        );
        assert_eq!(entries.get(CURRENT_HOME_LINK), None);
        assert_eq!(
            entries.get(HOME_LINK),
            Some(&fixture::link_factory(HOME_LINK, MACHINE_HOME))
        );
    }

    #[test]
    fn a_roll_back_while_the_home_of_the_machine_is_current_is_an_error() {
        let file_system = FileSystemFixture::default();
        let package_store = PackageStoreFixture::default();
        let transition = home_fixture::transition_factory(file_system, package_store);

        let outcome = transition.try_roll_back_home(STATE_DIRECTORY);

        assert_eq!(outcome, Err(Error::PreviousHomeAbsence));
        assert_eq!(transition.program_runner.programs(), Vec::<String>::new());
    }

    #[test]
    fn a_roll_back_after_a_switch_returns_to_the_home_active_before_the_switch() {
        let file_system = FileSystemFixture::default();
        file_system.insert_entry(fixture::directory_factory(PROFILE_DIRECTORY));
        file_system.insert_entry_names(PROFILE_DIRECTORY, &["home-1-link", "machine_home"]);
        file_system.insert_entry(fixture::link_factory(MACHINE_HOME_LINK, MACHINE_HOME));
        file_system.insert_entry(fixture::link_factory(FIRST_LINK, SECOND_HOME));
        let mut package_store = PackageStoreFixture::default();
        package_store.insert_generation(SECOND_STORE_PATH, SECOND_HOME);
        let transition = home_fixture::transition_factory(file_system, package_store);

        let activation = transition.try_activate_home(MACHINE_HOME, STATE_DIRECTORY);
        let switch = transition.try_switch_home(SECOND_STORE_PATH, STATE_DIRECTORY);
        let roll_back = transition.try_roll_back_home(STATE_DIRECTORY);

        let entries = transition.file_system.entries();
        assert_eq!(activation, Ok(MACHINE_HOME.to_owned()));
        assert_eq!(switch, Ok(SECOND_HOME.to_owned()));
        assert_eq!(roll_back, Ok(MACHINE_HOME.to_owned()));
        assert_eq!(entries.get(CURRENT_HOME_LINK), None);
        assert_eq!(
            entries.get(HOME_LINK),
            Some(&fixture::link_factory(HOME_LINK, MACHINE_HOME))
        );
    }

    #[test]
    fn the_ordinal_of_a_home_is_that_of_its_current_link_or_none_for_the_home_of_the_machine() {
        let profile = home_fixture::transition_factory(
            home_fixture::profile_factory(),
            PackageStoreFixture::default(),
        );
        let machine = home_fixture::transition_factory(
            FileSystemFixture::default(),
            PackageStoreFixture::default(),
        );

        let ordinals = [
            profile.try_read_home_ordinal(STATE_DIRECTORY),
            machine.try_read_home_ordinal(STATE_DIRECTORY),
        ];

        assert_eq!(ordinals, [Ok(Some(1)), Ok(None)]);
    }
}
