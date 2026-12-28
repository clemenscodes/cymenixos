import base64
import os
import pathlib
import socket
import subprocess
import sys
import tempfile
import time

command = os.environ["COMMAND"]
progress_seconds = 300
salt = base64.b64encode(b"s" * 32).decode()
passphrase = "passphrase"
touch_window = "window Touch a blinking card"
touch = f"{touch_window}:secret"


def list_processes():
    processes = set()
    for directory in pathlib.Path("/proc").iterdir():
        if not directory.name.isdigit():
            continue
        try:
            status = (directory / "stat").read_text().rpartition(")")[2]
        except OSError:
            continue
        if status.split()[0] != "Z":
            processes.add(int(directory.name))
    return processes


class Race:
    def __init__(self, name):
        self.name = name
        self.root = pathlib.Path(tempfile.mkdtemp())
        self.journal = self.root / "journal"
        self.journal.touch()
        self.cards = self.root / "cards"
        self.answers = self.root / "answers"
        self.script = self.root / "machine_script"
        self.runtime = self.root / "runtime"
        self.tokens = self.root / "tokens"
        for directory in (self.cards, self.answers, self.runtime, self.tokens):
            directory.mkdir()
        self.set_answers("Passphrase", passphrase, passphrase)
        self.sockets = []

    def set_card(self, name, *steps):
        draft = self.root / name
        draft.write_text("".join(f"{step}\n" for step in steps))
        draft.rename(self.cards / name)

    def set_answers(self, label, *lines):
        text = "".join(f"{line}\n" for line in lines)
        (self.answers / label).write_text(text)

    def set_machine(self, *steps):
        self.script.write_text("".join(f"{step}\n" for step in steps))
        self.open_socket("gnupg-remote/machine/S.gpg-agent")

    def open_socket(self, name):
        path = self.runtime / name
        path.parent.mkdir(parents=True)
        listener = socket.socket(socket.AF_UNIX)
        listener.bind(str(path))
        listener.listen(16)
        self.sockets.append(listener)

    def set_token(self, name, *steps, keyless_token=False):
        directory = self.tokens / name
        storage = directory / "tokens"
        storage.mkdir(parents=True)
        configuration = directory / "softhsm.conf"
        configuration.write_text(
            f"directories.tokendir = {storage}\nlog.level = ERROR\n"
        )
        (directory / "script").write_text(
            "".join(f"{step}\n" for step in steps)
        )
        environment = {**os.environ, "SOFTHSM2_CONF": str(configuration)}
        library = os.environ["TOKEN_LIBRARY"]
        pins = ["--pin", "123456", "--so-pin", "12345678"]
        subprocess.run(
            ["softhsm2-util", "--init-token", "--free", "--label", name, *pins],
            env=environment,
            check=True,
            stdout=subprocess.DEVNULL,
        )
        if keyless_token:
            return
        key = ["--keypairgen", "--key-type", "EC:prime256v1", "--id", "05"]
        subprocess.run(
            [
                "pkcs11-tool",
                *["--module", library, "--token-label", name],
                *["--login", "--pin", "123456", "--usage-derive", *key],
            ],
            env=environment,
            check=True,
            stdout=subprocess.DEVNULL,
        )
        if name != "here":
            self.open_socket(f"p11-kit-remote/{name}/pkcs11")

    def events(self):
        return self.journal.read_text().splitlines()

    def await_event(self, event, process):
        start = time.monotonic()
        while event not in self.events():
            if process.poll() is not None:
                self.fail(f"the command ended before {event}")
            if time.monotonic() - start > progress_seconds:
                self.fail(f"no {event}")
            time.sleep(0.02)

    def fail(self, description):
        print(f"error: card_race: {self.name}: {description}")
        print("\n".join(self.events()))
        for stream in ("output", "report"):
            path = self.root / stream
            if path.exists():
                print(path.read_text())
        sys.exit(1)

    def environment(self):
        return {
            **os.environ,
            "ANSWER_DIRECTORY": str(self.answers),
            "CARD_CHALLENGE": f"oro {salt}",
            "CARD_DIRECTORY": str(self.cards),
            "CARD_MACHINE_SCRIPT": str(self.script),
            "EVENT_JOURNAL": str(self.journal),
            "HOME": str(self.root),
            "LD_PRELOAD": os.environ["CARD_LIBRARY"],
            "PINENTRY_PROGRAM": os.environ["DIALOG_PROGRAM"],
            "PKCS11_CLIENT_MODULE": os.environ["TOKEN_MODULE"],
            "PKCS11_MODULE": os.environ["TOKEN_MODULE"],
            "TOKEN_DIRECTORY": str(self.tokens),
            "TMPDIR": str(self.root),
            "XDG_RUNTIME_DIR": str(self.runtime),
        }

    def start(self, *arguments):
        self.processes = list_processes()
        with (
            (self.root / "output").open("w") as output,
            (self.root / "report").open("w") as report,
        ):
            return subprocess.Popen(
                [command, *arguments],
                env=self.environment(),
                stdin=subprocess.PIPE,
                stdout=output,
                stderr=report,
                start_new_session=True,
            )

    def finish(self, process):
        try:
            status = process.wait(progress_seconds)
        except subprocess.TimeoutExpired:
            self.fail("the command did not end")
        time.sleep(0.5)
        remainder = list_processes() - self.processes
        if remainder:
            self.fail(f"processes outlived the race: {sorted(remainder)}")
        return status

    def run(self, *arguments):
        return self.finish(self.start(*arguments))

    def output(self):
        return (self.root / "output").read_text()

    def report(self):
        return (self.root / "report").read_text()

    def expect(self, condition, description):
        if not condition:
            self.fail(description)

    def expect_status(self, status, expectation=0):
        self.expect(status == expectation, f"the status is {status}")

    def expect_events(self, *expectation):
        events = self.events()
        absent = [event for event in expectation if event not in events]
        self.expect(not absent, f"absent: {absent}")

    def expect_count(self, prefix, expectation):
        count = sum(event.startswith(prefix) for event in self.events())
        self.expect(
            count == expectation, f"{prefix}: {count}, not {expectation}"
        )


def race_between_cards_here():
    race = Race("the card that answers second is cancelled")
    race.set_card("alpha", "never:secret")
    race.set_card("beta", "asked alpha:secret")
    race.expect_status(race.run("unlock", "oro"))
    race.expect_events("answered beta", "cancelled alpha")
    race.expect_count("asked", 2)
    race.expect_count("request Passphrase", 1)
    race.expect_count("request PIN", 0)
    race.expect_count("unlock key:", 1)


def race_won_by_the_machine():
    race = Race("a card of another machine cancels the card here")
    race.set_card("alpha", "never:secret")
    race.set_machine("asked alpha:secret")
    race.expect_status(race.run("unlock", "oro"))
    race.expect_events("answered machine", "cancelled alpha")
    race.expect_count("unlock key:", 1)
    race.expect("FIDO2 answered: machine" in race.report(), "no winner")


def race_won_here():
    race = Race("a card here cancels the request of another machine")
    race.set_card("alpha", "asked machine:secret")
    race.set_machine("never:secret")
    race.expect_status(race.run("unlock", "oro"))
    race.expect_events("answered alpha", "cancelled machine")
    race.expect_count("unlock key:", 1)


def race_with_a_failed_machine():
    race = Race("a machine that fails decides nothing")
    race.set_card("alpha", "failed machine:secret")
    race.set_machine("asked alpha:failure")
    race.expect_status(race.run("unlock", "oro"))
    race.expect_events("answered alpha")
    race.expect_count("cancelled", 0)


def race_with_a_removed_card():
    race = Race("a card pulled out leaves the race to the remaining card")
    race.set_card("alpha", "now:removal")
    race.set_card("beta", "removed alpha:secret")
    race.expect_status(race.run("unlock", "oro"))
    race.expect_events("removed alpha", "answered beta")
    race.expect_count("unlock key:", 1)


def race_with_an_untouched_card():
    race = Race("a card whose touch ran out is asked again")
    race.set_card("alpha", "now:timeout", "now:timeout", touch)
    race.expect_status(race.run("unlock", "oro"))
    race.expect_count("asked alpha", 3)
    race.expect_count("untouched alpha", 2)
    race.expect_count("answered alpha", 1)
    race.expect_count(touch_window, 1)
    race.expect_count("request Passphrase", 1)


def race_with_a_late_card():
    race = Race("a card plugged in later is found")
    process = race.start("unlock", "oro")
    race.await_event("listing", process)
    race.set_card("alpha", "now:secret")
    race.expect_status(race.finish(process))
    race.expect_count("answered alpha", 1)
    race.expect("FIDO2 here: waiting for a card" in race.report(), "no wait")


def race_that_the_caller_cancels():
    race = Race("a request whose input ends cancels its card and ends")
    race.set_card("alpha", "never:secret")
    process = race.start(
        *["card", "secret", "--relying-party", "oro", "--salt", salt]
    )
    race.await_event("asked alpha", process)
    process.stdin.close()
    status = race.finish(process)
    race.expect(status != 0, "a cancelled request reports success")
    race.expect(race.output() == "", "a cancelled request names a secret")


def enrollment(race, *names):
    output = race.root / "keys"
    options = ["--salt", salt, "--relying-party", "oro"]
    for name in names:
        options.extend(["--card", f"{name}=0000"])
    return ["enroll", *options, "--partial-cards", "--output", str(output)]


def collection_from_two_cards():
    race = Race("a collection counts the answers and ends with the last card")
    race.set_card("alpha", "now:secret")
    race.set_card("beta", "1 of 2:secret")
    race.set_card("gamma", "2 of 2:timeout")
    race.expect_status(race.run(*enrollment(race, "first", "second")))
    race.expect_events("answered alpha", "answered beta")
    race.expect_count("answered gamma", 0)
    race.expect_events(
        "window Touch each of your cards, one after another, for the disks "
        "of oro. Answered: 2 of 2"
    )
    race.expect_count("request Passphrase", 2)
    keys = (race.root / "keys").read_text().split()
    race.expect(len(keys) == 2, f"{len(keys)} keys")


def collection_with_a_new_credential():
    race = Race("a card without a credential makes it after a refused PIN")
    race.set_card("alpha", "now:absence", "now:secret")
    race.set_answers("PIN", "654321", "123456")
    race.expect_status(race.run(*enrollment(race, "first")))
    race.expect_events("absence alpha", "refused alpha", "credential alpha")
    race.expect_count("request PIN", 2)
    race.expect_count("credential alpha", 1)
    race.expect_count("answered alpha", 1)


def read_recipient(race, location):
    environment = race.environment()
    if location != "here":
        path = race.runtime / "p11-kit-remote" / location / "pkcs11"
        environment["P11_KIT_SERVER_ADDRESS"] = f"unix:path={path}"
    process = subprocess.Popen(
        [command, "card", "recipients", "--location", location],
        env=environment,
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        start_new_session=True,
        text=True,
    )
    lines = process.stdout.read().splitlines()
    race.expect_status(process.wait())
    return lines[0].split()[-1]


def seal_document(race, *locations):
    options = []
    for location in locations:
        options.extend(["--recipient", read_recipient(race, location)])
    document = race.root / "document.age"
    subprocess.run(
        [command, "seal", str(document), *options],
        env=race.environment(),
        check=True,
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
    )
    race.journal.write_text("")
    return document


def token_race(name, *steps):
    race = Race(name)
    race.set_token("here", *steps)
    return race


def decrypt(race, document):
    return race.run("card", "decryption", str(document))


def decryption_with_a_refused_pin():
    race = token_race("a refused PIN is asked again", touch)
    document = seal_document(race, "here")
    race.set_answers("PIN", "654321", "123456")
    race.expect_status(decrypt(race, document))
    race.expect(race.output().strip() == passphrase, "another plaintext")
    race.expect_count("request PIN", 2)
    race.expect_count("asked here", 1)
    race.expect_count(touch_window, 1)


def decryption_with_a_single_pin_and_touch():
    race = token_race("a decryption asks one PIN and one touch", touch)
    document = seal_document(race, "here")
    race.set_answers("PIN", "123456")
    race.expect_status(decrypt(race, document))
    race.expect(race.output().strip() == passphrase, "another plaintext")
    race.expect_count("request PIN", 1)
    race.expect_count("asked here", 1)
    race.expect_count(touch_window, 1)


def decryption_with_an_untouched_card():
    race = token_race(
        "a touch that ran out is asked again", "now:timeout", "now:secret"
    )
    document = seal_document(race, "here")
    race.set_answers("PIN", "123456")
    race.expect_status(decrypt(race, document))
    race.expect_count("asked here", 2)
    race.expect_count("request PIN", 1)


def decryption_that_nobody_touches():
    race = token_race("a card without a touch ends", *["now:timeout"] * 8)
    document = seal_document(race, "here")
    race.set_answers("PIN", "123456")
    race.expect(decrypt(race, document) != 0, "a decryption without a touch")
    race.expect(race.output() == "", "a plaintext without a touch")
    race.expect_count("asked here", 4)


def decryption_with_a_late_token():
    race = token_race("a token plugged in later decrypts", "now:secret")
    document = seal_document(race, "here")
    race.set_answers("PIN", "123456")
    absence = race.tokens / "here" / "absence"
    absence.touch()
    process = race.start("card", "decryption", str(document))
    race.await_event("absent here", process)
    absence.unlink()
    race.expect_status(race.finish(process))
    race.expect(race.output().strip() == passphrase, "another plaintext")


def decryption_won_by_the_machine():
    race = token_race("a token of another machine wins", "never:secret")
    race.set_token("machine", "asked here:secret")
    document = seal_document(race, "here", "machine")
    race.set_answers("PIN", "123456", "123456")
    race.expect_status(decrypt(race, document))
    race.expect(race.output().strip() == passphrase, "another plaintext")
    race.expect_count("answered here", 0)
    race.expect_count("answered machine", 1)
    race.expect(
        "the card in machine decrypted" in race.report(), "no winner"
    )


def recipients_from_the_first_token():
    race = token_race("the first token that answers names the recipients")
    race.set_token("machine")
    (race.tokens / "here" / "absence").touch()
    race.expect_status(race.run("card", "recipients"))
    race.expect(race.output().count("age1") == 1, "another recipient count")


def recipients_without_a_key():
    race = Race("a card without a key of age is named")
    race.set_token("here", keyless_token=True)
    race.set_token("machine")
    race.expect_status(race.run("card", "recipients"))
    race.expect(race.output().count("age1") == 1, "another recipient count")
    race.expect("has no key of age" in race.report(), "no name of the card")
    race.expect("waiting for a card" not in race.report(), "a wait")


cases = [
    race_between_cards_here,
    race_won_by_the_machine,
    race_won_here,
    race_with_a_failed_machine,
    race_with_a_removed_card,
    race_with_an_untouched_card,
    race_with_a_late_card,
    race_that_the_caller_cancels,
    collection_from_two_cards,
    collection_with_a_new_credential,
    decryption_with_a_single_pin_and_touch,
    decryption_with_a_refused_pin,
    decryption_with_an_untouched_card,
    decryption_that_nobody_touches,
    decryption_with_a_late_token,
    decryption_won_by_the_machine,
    recipients_from_the_first_token,
    recipients_without_a_key,
]
for case in cases:
    case()
    print(f"card_race: {case.__name__}", flush=True)
