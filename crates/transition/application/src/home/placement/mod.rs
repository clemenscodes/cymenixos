pub mod parts;

use transition_core_entry::entry::Entry;
use transition_core_entry::presence::Presence;

use crate::Error;
use crate::composition::Composition;
use crate::entry_placement::EntryPlacement;
use crate::error::file_system_error;
use crate::error::record_error;
use crate::port::file_system::FileSystem;
use crate::port::record_reader::RecordReader;
use crate::synchronizer::record_path;
use parts::HomePlacementParts;

const RECORD_NAME: &str = "configuration";

pub struct HomePlacement<C: Composition> {
    file_system: C::FileSystem,
    record_reader: C::RecordReader,
}

impl<C: Composition> From<HomePlacementParts<C>> for HomePlacement<C> {
    fn from(parts: HomePlacementParts<C>) -> Self {
        let HomePlacementParts {
            file_system,
            record_reader,
        } = parts;
        Self {
            file_system,
            record_reader,
        }
    }
}

impl<C: Composition> HomePlacement<C> {
    pub fn try_place_home(
        &self,
        home_generation: &str,
        state_directory: &str,
    ) -> Result<(), Error> {
        let stated_path = record_path(home_generation, RECORD_NAME);
        let kept_path = record_path(state_directory, RECORD_NAME);
        let desired_entries = self
            .record_reader
            .try_read_entries(&stated_path)
            .map_err(|error| record_error(&stated_path, &error))?;
        let stated_file = self.record_reader.record_file(&stated_path);
        let kept_file = self.record_reader.record_file(&kept_path);
        let previous_entries = self.try_read_kept_entries(&kept_path, &kept_file)?;
        let file_system = &self.file_system;
        let placement = EntryPlacement::from(file_system);
        placement.try_place_entries(desired_entries, previous_entries)?;
        let record_text = self
            .file_system
            .try_read_text(&stated_file)
            .map_err(|error| file_system_error(&stated_file, &error))?;
        self.file_system
            .try_write_text(&kept_file, &record_text)
            .map_err(|error| file_system_error(&kept_file, &error))
    }

    fn try_read_kept_entries(&self, kept_path: &str, kept_file: &str) -> Result<Vec<Entry>, Error> {
        let presence = self
            .file_system
            .try_read_presence(kept_file)
            .map_err(|error| file_system_error(kept_file, &error))?;
        match presence {
            Presence::Absence => Ok(Vec::new()),
            Presence::Link { .. } | Presence::Entry => self
                .record_reader
                .try_read_entries(kept_path)
                .map_err(|error| record_error(kept_path, &error)),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::file_system::FileSystemFixture;
    use crate::fixture::record_reader::RecordReaderFixture;

    const HOME_GENERATION: &str = "/nix/store/b-home-alice";
    const STATED_RECORD: &str = "/nix/store/b-home-alice/configuration";
    const STATE_DIRECTORY: &str = "/home/alice/.local/state/cymenixos";
    const KEPT_RECORD: &str = "/home/alice/.local/state/cymenixos/configuration";
    const STATED_FILE: &str = "/nix/store/b-home-alice/configuration.record";
    const KEPT_FILE: &str = "/home/alice/.local/state/cymenixos/configuration.record";
    const KITTY_PATH: &str = "/home/alice/.config/kitty/kitty.conf";

    mod home_fixture {
        use super::*;

        pub fn stated_entries_factory() -> Vec<Entry> {
            vec![
                fixture::file_factory(KITTY_PATH, "/nix/store/b-kitty.conf"),
                fixture::directory_factory("/home/alice/.gnupg"),
                fixture::link_factory(
                    "/home/alice/.local/state/cymenixos/profile",
                    "/nix/store/b-programs",
                ),
            ]
        }

        pub fn placement_factory(
            records: RecordReaderFixture,
            file_system: FileSystemFixture,
        ) -> HomePlacement<CompositionFixture> {
            let parts = HomePlacementParts {
                file_system,
                record_reader: records,
            };
            HomePlacement::from(parts)
        }
    }

    #[test]
    fn a_first_placement_places_every_entry_of_the_home_and_keeps_its_record() {
        let mut records = RecordReaderFixture::default();
        let stated_entries = home_fixture::stated_entries_factory();
        records.insert_entries(STATED_RECORD, stated_entries);
        let file_system = FileSystemFixture::default();
        file_system.insert_text(STATED_FILE, "the record of b");
        let placement = home_fixture::placement_factory(records, file_system);

        let outcome = placement.try_place_home(HOME_GENERATION, STATE_DIRECTORY);

        assert_eq!(outcome, Ok(()));
        assert_eq!(
            placement.file_system.operations(),
            vec![
                format!("place {KITTY_PATH}"),
                "place /home/alice/.gnupg".to_owned(),
                "place /home/alice/.local/state/cymenixos/profile".to_owned(),
            ]
        );
        assert_eq!(
            placement.file_system.texts().get(KEPT_FILE),
            Some(&"the record of b".to_owned())
        );
    }

    #[test]
    fn a_placement_removes_every_link_and_file_the_kept_record_names_and_the_home_drops() {
        let mut records = RecordReaderFixture::default();
        let stated_entries = vec![fixture::file_factory(KITTY_PATH, "/nix/store/b-kitty.conf")];
        records.insert_entries(STATED_RECORD, stated_entries);
        let kept_entries = vec![
            fixture::file_factory(KITTY_PATH, "/nix/store/a-kitty.conf"),
            fixture::file_factory("/home/alice/.config/mpd/mpd.conf", "/nix/store/a-mpd.conf"),
            fixture::link_factory("/home/alice/.local/bin/mpc", "/nix/store/a-mpc/bin/mpc"),
            fixture::directory_factory("/home/alice/.local/share/mpd"),
        ];
        records.insert_entries(KEPT_RECORD, kept_entries);
        let file_system = FileSystemFixture::default();
        file_system.insert_text(STATED_FILE, "the record of b");
        file_system.insert_text(KEPT_FILE, "the record of a");
        let placement = home_fixture::placement_factory(records, file_system);

        let outcome = placement.try_place_home(HOME_GENERATION, STATE_DIRECTORY);

        assert_eq!(outcome, Ok(()));
        assert_eq!(
            placement.file_system.operations(),
            vec![
                "remove /home/alice/.local/bin/mpc".to_owned(),
                "remove /home/alice/.config/mpd/mpd.conf".to_owned(),
                format!("place {KITTY_PATH}"),
            ]
        );
        assert_eq!(
            placement.file_system.texts().get(KEPT_FILE),
            Some(&"the record of b".to_owned())
        );
    }

    #[test]
    fn a_link_of_the_home_that_points_to_its_target_stays_as_it_is() {
        let mut records = RecordReaderFixture::default();
        let profile = fixture::link_factory(
            "/home/alice/.local/state/cymenixos/profile",
            "/nix/store/b-programs",
        );
        let stated_entries = vec![profile.clone()];
        records.insert_entries(STATED_RECORD, stated_entries);
        let file_system = FileSystemFixture::default();
        file_system.insert_entry(profile);
        file_system.insert_text(STATED_FILE, "the record of b");
        let placement = home_fixture::placement_factory(records, file_system);

        let outcome = placement.try_place_home(HOME_GENERATION, STATE_DIRECTORY);

        assert_eq!(outcome, Ok(()));
        assert_eq!(placement.file_system.operations(), Vec::<String>::new());
    }

    #[test]
    fn a_home_generation_without_its_record_is_an_error_and_places_nothing() {
        let records = RecordReaderFixture::default();
        let file_system = FileSystemFixture::default();
        let placement = home_fixture::placement_factory(records, file_system);

        let outcome = placement.try_place_home(HOME_GENERATION, STATE_DIRECTORY);

        assert_eq!(
            outcome,
            Err(Error::Record {
                path: STATED_RECORD.to_owned(),
                description: format!("{STATED_RECORD} is absent"),
            })
        );
        assert_eq!(placement.file_system.operations(), Vec::<String>::new());
        assert_eq!(placement.file_system.texts().get(KEPT_FILE), None);
    }
}
