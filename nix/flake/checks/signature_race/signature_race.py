import concurrent.futures
import os
import pathlib
import subprocess
import tempfile
import time

program = os.environ["SIGNATURE_PROGRAM"]
progress_seconds = 60
matcha = "D27600012401000000003186192400000"
sequwitie = "D27600012401000000003163124400000"
foreign = "D27600012401000000003795577500000"


class Race:
    def __init__(self, name):
        self.name = name
        self.root = pathlib.Path(tempfile.mkdtemp())
        for directory in ("cards", "answers", "touches", "first", "home/private-keys-v1.d"):
            (self.root / directory).mkdir(parents=True)
        (self.root / "journal").touch()
        stub = self.root / "home/private-keys-v1.d" / ("A" * 40 + ".key")
        stub.write_text(
            f"Key: (shadowed)\nToken: {sequwitie} OPENPGP.1 - x\n"
            f"Token: {matcha} OPENPGP.1 - x\n"
        )

    def write(self, directory, machine, *lines):
        draft = self.root / f"draft-{machine}"
        draft.write_text("".join(f"{line}\n" for line in lines))
        draft.rename(self.root / directory / machine)

    def set_cards(self, machine, *serials):
        self.write("cards", machine, *serials)

    def leave(self, machine):
        (self.root / "cards" / machine).unlink()

    def answer(self, machine, *answers):
        self.write("answers", machine, *answers)

    def touch(self, machine, *outcomes):
        self.write("touches", machine, *outcomes)

    def start(self):
        environment = {
            **os.environ,
            "RACE_DIRECTORY": str(self.root),
            "TMPDIR": str(self.root),
            "XDG_RUNTIME_DIR": str(self.root / "runtime"),
            "HOSTNAME": "amaru",
        }
        self.output = (self.root / "output").open("w+")
        self.report = (self.root / "report").open("w+")
        self.process = subprocess.Popen(
            [program, "--status-fd=2", "-bsau", "SIGNINGKEY"],
            env=environment,
            stdin=subprocess.PIPE,
            stdout=self.output,
            stderr=self.report,
        )
        self.process.stdin.write(b"payload\n")
        self.process.stdin.close()

    def events(self, prefix=""):
        lines = (self.root / "journal").read_text().splitlines()
        return [line for line in lines if line.startswith(prefix)]

    def windows(self, machine):
        return [line.split(" ", 2)[2] for line in self.events(f"window {machine} ")]

    def fail(self, description):
        print(f"error: signature_race: {self.name}: {description}")
        print("\n".join(self.events()))
        print((self.root / "report").read_text(), flush=True)
        os._exit(1)

    def expect(self, condition, description):
        if not condition:
            self.fail(description)

    def wait(self, condition, description):
        start = time.monotonic()
        while not condition():
            if self.process.poll() is not None:
                self.fail(f"ended before: {description}")
            if time.monotonic() - start > progress_seconds:
                self.fail(f"missing: {description}")
            time.sleep(0.02)

    def finish(self, signature):
        try:
            status = self.process.wait(progress_seconds)
        except subprocess.TimeoutExpired:
            self.fail("no end")
        text = (self.root / "output").read_text()
        if signature is None:
            self.expect(status != 0 and text == "", "a signature without a card")
            return
        self.expect(status == 0, f"status {status}")
        self.expect(text == f"SIGNATURE-{signature}\n", f"output {text!r}")

    def verify_secrecy(self):
        for path in self.root.rglob("*"):
            test_file = path.name in ("journal",) or path.parent.name in (
                "answers",
                "touches",
            )
            if path.is_file() and not test_file and "pin-" in path.read_text():
                self.fail(f"the pin in {path}")

    def verify_processes(self):
        time.sleep(0.2)
        for directory in pathlib.Path("/proc").iterdir():
            if not directory.name.isdigit():
                continue
            try:
                text = (directory / "environ").read_bytes()
                state = (directory / "stat").read_text().rpartition(")")[2].split()[0]
            except OSError:
                continue
            if str(self.root).encode() in text and state != "Z":
                command = (directory / "cmdline").read_bytes()
                self.fail(f"a process remains: {command}")


def names(serial, machine):
    return lambda text: f"{serial[20:28]}+in+{machine}%0A" in text


def insertion(serial, machine):
    return lambda text: (
        f"{serial[20:28]}" in text and f"Insert+it+in+{machine}," in text
    )


def key_here_alone():
    race = Race("key_here_alone")
    race.set_cards("local", matcha)
    race.set_cards("nani")
    race.start()
    race.wait(lambda: race.windows("local") and race.windows("nani"), "both windows")
    race.expect(names(matcha, "amaru")(race.windows("local")[0]), "the own card")
    race.expect(insertion(sequwitie, "nani")(race.windows("nani")[0]), "the insertion")
    race.expect(matcha[20:28] not in race.windows("nani")[0], "a key plugged in elsewhere")
    time.sleep(2.5)
    race.answer("local", f"pin-{matcha}")
    race.touch("local", "touch")
    race.finish(matcha)
    race.expect(len(race.windows("nani")) == 1, "a second window there")
    race.expect(race.events("closed nani"), "the window there after the signature")
    return race


def key_there_alone():
    race = Race("key_there_alone")
    race.set_cards("local")
    race.set_cards("nani", sequwitie)
    race.start()
    race.wait(lambda: race.windows("nani"), "the window there")
    race.expect(names(sequwitie, "nani")(race.windows("nani")[0]), "the own card")
    time.sleep(2.5)
    race.answer("nani", f"pin-{sequwitie}")
    race.touch("nani", "touch")
    race.finish(sequwitie)
    race.expect(len(race.windows("local")) == 1, "a second window here")
    race.expect(insertion(matcha, "amaru")(race.windows("local")[0]), "the insertion")
    return race


def card_in_both_machines():
    race = Race("card_in_both_machines")
    race.set_cards("local", matcha)
    race.set_cards("nani", sequwitie)
    race.start()
    race.wait(lambda: race.windows("nani") and race.windows("local"), "both windows")
    race.expect(names(matcha, "amaru")(race.windows("local")[0]), "the own card here")
    race.expect(names(sequwitie, "nani")(race.windows("nani")[0]), "the own card there")
    race.answer("local", f"pin-{matcha}")
    race.answer("nani", f"pin-{sequwitie}")
    race.wait(lambda: len(race.events("signer")) == 2, "both signers")
    race.touch("nani", "touch")
    race.finish(sequwitie)
    pins = {line for line in race.events("signer")}
    race.expect(
        pins == {f"signer local pin pin-{matcha}", f"signer nani pin pin-{sequwitie}"},
        "a pin for another card",
    )
    return race


def card_plugged_in_while_window_open():
    race = Race("card_plugged_in_while_window_open")
    race.set_cards("local", matcha)
    race.set_cards("nani")
    race.start()
    race.wait(lambda: race.windows("local") and race.windows("nani"), "both windows")
    race.set_cards("nani", sequwitie)
    time.sleep(2.5)
    race.answer("nani", f"pin-{sequwitie}")
    race.touch("nani", "touch")
    race.finish(sequwitie)
    race.expect(len(race.windows("local")) == 1, "a second window here")
    race.expect(len(race.windows("nani")) == 1, "a second window there")
    return race


def card_pulled_out_while_window_open():
    race = Race("card_pulled_out_while_window_open")
    race.set_cards("local", matcha)
    race.set_cards("nani", sequwitie)
    race.start()
    race.wait(lambda: race.windows("local") and race.windows("nani"), "both windows")
    race.set_cards("nani")
    time.sleep(2.5)
    race.expect(len(race.windows("local")) == 1, "a second window here")
    race.set_cards("nani", sequwitie)
    race.answer("nani", f"pin-{sequwitie}")
    race.touch("nani", "touch")
    race.finish(sequwitie)
    return race


def machine_joins():
    race = Race("machine_joins")
    race.set_cards("local")
    race.start()
    time.sleep(2.5)
    race.set_cards("nani", sequwitie)
    race.wait(lambda: race.windows("nani"), "the window of the joined machine")
    race.answer("nani", f"pin-{sequwitie}")
    race.touch("nani", "touch")
    race.finish(sequwitie)
    return race


def machine_leaves():
    race = Race("machine_leaves")
    race.set_cards("local", matcha)
    race.set_cards("nani", sequwitie)
    race.start()
    race.wait(lambda: race.windows("nani") and race.windows("local"), "both windows")
    race.leave("nani")
    time.sleep(2.5)
    race.answer("local", f"pin-{matcha}")
    race.touch("local", "touch")
    race.finish(matcha)
    race.expect(len(race.windows("local")) == 1, "a second window here")
    return race


def missed_touch():
    race = Race("missed_touch")
    race.set_cards("local")
    race.set_cards("nani", sequwitie)
    race.start()
    race.answer("nani", f"pin-{sequwitie}")
    race.touch("nani", "missed", "missed", "touch")
    race.finish(sequwitie)
    race.expect(len(race.events("signer nani")) == 3, "the repeated touch")
    race.expect(len(race.windows("nani")) == 1, "a second request of the pin")
    return race


def wrong_pin():
    race = Race("wrong_pin")
    race.set_cards("local", matcha)
    race.start()
    race.answer("local", "pin-wrong", f"pin-{matcha}")
    race.touch("local", "touch", "touch")
    race.finish(matcha)
    race.expect("Wrong+PIN" not in race.windows("local")[0], "an early error")
    race.expect(len(race.windows("local")) == 2, "the second request of the pin")
    return race


def no_card_yet():
    race = Race("no_card_yet")
    race.set_cards("local")
    race.set_cards("nani")
    race.start()
    race.wait(lambda: race.windows("local") and race.windows("nani"), "both windows")
    for machine, title in (("local", "amaru"), ("nani", "nani")):
        for serial in (matcha, sequwitie):
            race.expect(insertion(serial, title)(race.windows(machine)[0]), "the insertion")
    race.answer("nani", f"pin-{sequwitie}")
    race.wait(lambda: race.events("answer nani"), "the pin before the card")
    time.sleep(2.5)
    race.expect(not race.events("signer"), "a signer without a card")
    race.set_cards("nani", sequwitie)
    race.touch("nani", "touch")
    race.finish(sequwitie)
    race.expect(len(race.windows("nani")) == 1, "a second window there")
    return race


def foreign_card():
    race = Race("foreign_card")
    race.set_cards("local", foreign)
    race.set_cards("nani", sequwitie)
    race.start()
    race.wait(lambda: race.windows("nani"), "the window there")
    time.sleep(2.5)
    race.answer("nani", f"pin-{sequwitie}")
    race.touch("nani", "touch")
    race.finish(sequwitie)
    race.expect(insertion(matcha, "amaru")(race.windows("local")[0]), "the insertion")
    race.expect(len(race.windows("local")) == 1, "a second window here")
    return race


def two_cards_with_the_key():
    race = Race("two_cards_with_the_key")
    race.set_cards("local", matcha, sequwitie)
    race.set_cards("nani")
    race.start()
    race.wait(lambda: race.windows("local"), "the window")
    time.sleep(2.5)
    race.expect(not race.windows("nani"), "a window for a card that is plugged in here")
    race.expect(names(sequwitie, "amaru")(race.windows("local")[0]), "the named card")
    race.answer("local", f"pin-{sequwitie}")
    race.touch("local", "touch")
    race.finish(sequwitie)
    return race


def awaited_card_appears_elsewhere():
    race = Race("awaited_card_appears_elsewhere")
    race.set_cards("local")
    race.set_cards("nani", matcha)
    race.start()
    race.answer("local", f"pin-{sequwitie}")
    race.wait(lambda: race.events("answer local"), "the pin before the card")
    race.set_cards("nani", sequwitie)
    own_card = names(sequwitie, "nani")
    race.wait(lambda: any(map(own_card, race.windows("nani"))), "its own window")
    race.expect(not race.events("signer"), "a pin of another window")
    race.answer("nani", f"pin-{sequwitie}")
    race.touch("nani", "touch")
    race.finish(sequwitie)
    return race


def occupied_pinentry():
    race = Race("occupied_pinentry")
    race.set_cards("local", matcha)
    race.start()
    race.answer("local", "ERR 67108926 Timeout <GPG Agent>", f"pin-{matcha}")
    race.touch("local", "touch")
    race.finish(matcha)
    race.expect(len(race.windows("local")) == 2, "the request after the other window")
    race.expect("ran+out" not in race.windows("local")[1], "an error of no window")
    return race


def cancelled_windows():
    race = Race("cancelled_windows")
    race.set_cards("local", matcha)
    race.set_cards("nani", sequwitie)
    race.start()
    race.answer("local", "ERR 83886179 cancelled")
    race.answer("nani", "ERR 83886179 cancelled")
    race.finish(None)
    race.expect(len(race.events("window")) == 2, "a window after its end")
    return race


def run(case):
    race = case()
    race.verify_secrecy()
    race.verify_processes()
    return case.__name__


cases = (
    key_here_alone,
    key_there_alone,
    card_in_both_machines,
    card_plugged_in_while_window_open,
    card_pulled_out_while_window_open,
    machine_joins,
    machine_leaves,
    missed_touch,
    wrong_pin,
    no_card_yet,
    foreign_card,
    two_cards_with_the_key,
    awaited_card_appears_elsewhere,
    occupied_pinentry,
    cancelled_windows,
)
with concurrent.futures.ThreadPoolExecutor(len(cases)) as executor:
    for name in executor.map(run, cases):
        print(f"signature_race: {name}", flush=True)
