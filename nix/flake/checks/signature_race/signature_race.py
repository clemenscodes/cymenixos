import concurrent.futures
import os
import pathlib
import socket
import subprocess
import tempfile
import time

program = os.environ["SIGNATURE_PROGRAM"]
progress_seconds = 60
matcha = "D2760001240100000006318619240000"
sequwitie = "D2760001240100000006316312440000"
foreign = "D2760001240100000006379557750000"


class Race:
    def __init__(self, name):
        self.name = name
        self.root = pathlib.Path(tempfile.mkdtemp())
        for directory in ("cards", "answers", "buttons", "touches"):
            (self.root / directory).mkdir(parents=True)
        (self.root / "home/private-keys-v1.d").mkdir(parents=True)
        remote_directory = self.root / "runtime/gnupg-remote/nani"
        remote_directory.mkdir(parents=True)
        self.forwarded_socket = socket.socket(socket.AF_UNIX)
        self.forwarded_socket.bind(str(remote_directory / "S.gpg-agent"))
        self.link = self.root / "runtime/gnupg/d.nani/S.gpg-agent"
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

    def press(self, machine, button):
        self.write("buttons", machine, button)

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

    def insertions(self, machine):
        return [line.split(" ", 2)[2] for line in self.events(f"insertion {machine} ")]

    def steps(self, machine):
        lines = [line.split(" ", 2) for line in self.events()]
        return [words[0] for words in lines if words[1] == machine]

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


def key_here_alone():
    race = Race("key_here_alone")
    race.set_cards("local", matcha)
    race.set_cards("nani")
    race.start()
    race.wait(lambda: race.windows("local"), "the window")
    time.sleep(2.5)
    race.expect(race.insertions("nani") == ["31631244"], "the absent card there")
    race.answer("local", f"pin-{matcha}")
    race.touch("local", "touch")
    race.finish(matcha)
    return race


def absent_card_there():
    race = Race("absent_card_there")
    race.set_cards("local", matcha)
    race.set_cards("nani")
    race.start()
    race.wait(lambda: race.windows("local"), "the window here")
    race.wait(lambda: race.insertions("nani"), "the insertion there")
    race.expect(race.insertions("nani") == ["31631244"], "the name of the absent card")
    race.set_cards("nani", sequwitie)
    race.wait(lambda: race.windows("nani"), "the window there")
    race.expect(not race.insertions("local"), "an insertion here")
    race.expect(not race.events("closed local"), "the end of the window here")
    race.answer("nani", f"pin-{sequwitie}")
    race.touch("nani", "touch")
    race.finish(sequwitie)
    race.expect(race.steps("local") == ["window", "closed"], "the steps here")
    return race


def busy_reader():
    race = Race("busy_reader")
    race.set_cards("local", "busy", matcha)
    race.set_cards("nani")
    race.start()
    time.sleep(8)
    race.expect(not race.events("insertion"), "a card named before its machine answers")
    race.set_cards("local", matcha)
    race.wait(lambda: race.insertions("nani"), "the insertion there")
    race.expect(race.insertions("nani") == ["31631244"], "the name of the absent card")
    race.answer("local", f"pin-{matcha}")
    race.touch("local", "touch")
    race.finish(matcha)
    return race


def two_cards_here():
    race = Race("two_cards_here")
    race.set_cards("local", matcha, sequwitie)
    race.set_cards("nani")
    race.start()
    race.wait(lambda: race.windows("local"), "the window")
    time.sleep(2.5)
    race.expect(not race.steps("nani"), "an insertion of a card that is plugged in")
    race.answer("local", f"pin-{matcha}")
    race.touch("local", "touch")
    race.finish(matcha)
    return race


def key_there_alone():
    race = Race("key_there_alone")
    race.set_cards("local")
    race.set_cards("nani", sequwitie)
    race.start()
    race.wait(lambda: race.windows("nani"), "the window there")
    time.sleep(2.5)
    race.expect(race.insertions("local") == ["31861924"], "the absent card here")
    race.answer("nani", f"pin-{sequwitie}")
    race.touch("nani", "touch")
    race.finish(sequwitie)
    return race


def card_in_both_machines():
    race = Race("card_in_both_machines")
    race.set_cards("local", matcha)
    race.set_cards("nani", sequwitie)
    race.start()
    race.wait(lambda: race.windows("nani") and race.windows("local"), "both windows")
    race.expect(not race.events("insertion"), "the insertion of a card that is there")
    race.answer("local", f"pin-{matcha}")
    race.answer("nani", f"pin-{sequwitie}")
    race.wait(lambda: len(race.events("signer")) == 2, "both signers")
    race.touch("nani", "touch")
    race.finish(sequwitie)
    return race


def start_without_card(name):
    race = Race(name)
    race.set_cards("local")
    race.set_cards("nani")
    race.start()
    race.wait(
        lambda: race.insertions("local") and race.insertions("nani"), "both insertions"
    )
    time.sleep(2.5)
    race.expect(not race.events("window"), "a request of a pin without a card")
    race.expect(
        race.events("insertion")[0].endswith("31631244 31861924")
        and len(race.events("insertion")) == 2,
        "one insertion with both cards",
    )
    return race


def no_card_then(name, machine, other):
    race = start_without_card(name)
    race.set_cards(machine, sequwitie)
    race.wait(lambda: race.windows(machine), "the window of the pin")
    race.expect(
        race.steps(machine) == ["insertion", "closed", "window"], "the steps of the card"
    )
    race.wait(lambda: len(race.insertions(other)) == 2, "the absent card of the other")
    race.expect(race.insertions(other)[1] == "31861924", "the name of the absent card")
    race.answer(machine, f"pin-{sequwitie}")
    race.touch(machine, "touch")
    race.finish(sequwitie)
    race.expect(race.windows(other) == [], "a request of a pin at the other")
    return race


def no_card_then_here():
    return no_card_then("no_card_then_here", "local", "nani")


def no_card_then_there():
    return no_card_then("no_card_then_there", "nani", "local")


def pressed_button_without_card():
    race = start_without_card("pressed_button_without_card")
    race.press("nani", "OK")
    race.wait(lambda: len(race.insertions("nani")) == 2, "the insertion again")
    race.expect(not race.events("window"), "a request of a pin without a card")
    race.set_cards("nani", sequwitie)
    race.answer("nani", f"pin-{sequwitie}")
    race.touch("nani", "touch")
    race.finish(sequwitie)
    return race


def moved_card():
    race = Race("moved_card")
    race.set_cards("local")
    race.set_cards("nani", sequwitie)
    race.start()
    race.wait(lambda: race.windows("nani"), "the window there")
    race.set_cards("nani")
    race.set_cards("local", sequwitie)
    race.wait(lambda: race.windows("local"), "the window here")
    race.wait(lambda: race.events("closed nani"), "the end of the window there")
    race.answer("local", f"pin-{sequwitie}")
    race.touch("local", "touch")
    race.finish(sequwitie)
    race.expect(len(race.windows("nani")) == 1, "a second window there")
    return race


def machine_joins():
    race = Race("machine_joins")
    race.set_cards("local")
    race.start()
    race.wait(lambda: race.insertions("local"), "the insertion here")
    race.set_cards("nani", sequwitie)
    race.wait(lambda: race.windows("nani"), "the window of the joined machine")
    race.answer("nani", f"pin-{sequwitie}")
    race.touch("nani", "touch")
    race.finish(sequwitie)
    race.expect(race.windows("local") == [], "a request of a pin here")
    return race


def machine_leaves():
    race = Race("machine_leaves")
    race.set_cards("local")
    race.set_cards("nani", sequwitie)
    race.start()
    race.wait(lambda: race.windows("nani"), "the window there")
    race.leave("nani")
    race.wait(lambda: race.insertions("local"), "the insertion here")
    race.set_cards("local", matcha)
    race.answer("local", f"pin-{matcha}")
    race.touch("local", "touch")
    race.finish(matcha)
    return race


def missing_link():
    race = Race("missing_link")
    race.set_cards("local")
    race.set_cards("nani", sequwitie)
    race.expect(not race.link.parent.exists(), "a link before the signature")
    race.start()
    race.wait(lambda: race.windows("nani"), "the window without a link")
    race.answer("nani", f"pin-{sequwitie}")
    race.touch("nani", "touch")
    race.finish(sequwitie)
    return race


def lost_link():
    race = Race("lost_link")
    race.set_cards("local")
    race.start()
    race.wait(lambda: race.link.exists(), "the link")
    race.link.unlink()
    race.set_cards("nani", sequwitie)
    race.wait(lambda: race.windows("nani"), "the window after the loss of the link")
    race.answer("nani", f"pin-{sequwitie}")
    race.touch("nani", "touch")
    race.finish(sequwitie)
    return race


def occupied_link():
    race = Race("occupied_link")
    race.set_cards("local")
    race.set_cards("nani", sequwitie)
    race.link.parent.mkdir(parents=True)
    foreign_socket = socket.socket(socket.AF_UNIX)
    foreign_socket.bind(str(race.link))
    race.start()
    race.wait(lambda: race.windows("nani"), "the window behind another socket")
    race.answer("nani", f"pin-{sequwitie}")
    race.touch("nani", "touch")
    race.finish(sequwitie)
    return race


def repeated_request(name, answers, touches):
    race = Race(name)
    race.set_cards("local")
    race.set_cards("nani", sequwitie)
    race.start()
    race.answer("nani", *answers, f"pin-{sequwitie}")
    race.touch("nani", *touches, "touch")
    race.finish(sequwitie)
    race.expect(race.steps("nani").count("window") == 2, "the second request")
    race.expect(not race.windows("local"), "a request of a pin here")
    return race


def missed_touch():
    return repeated_request("missed_touch", [f"pin-{sequwitie}"], ["missed"])


def wrong_pin():
    return repeated_request("wrong_pin", ["pin-wrong"], [])


def expired_window():
    return repeated_request("expired_window", ["Timeout"], [])


def foreign_card():
    race = Race("foreign_card")
    race.set_cards("local", foreign)
    race.start()
    race.wait(lambda: race.insertions("local"), "the insertion beside another card")
    race.set_cards("local", foreign, sequwitie)
    race.answer("local", f"pin-{sequwitie}")
    race.touch("local", "touch")
    race.finish(sequwitie)
    return race


def cancelled_windows():
    race = Race("cancelled_windows")
    race.set_cards("local", matcha)
    race.set_cards("nani", sequwitie)
    race.start()
    race.answer("local", "Cancel")
    race.answer("nani", "Cancel")
    race.finish(None)
    race.expect(len(race.events("window")) == 2, "a window after its end")
    return race


def cancelled_insertions():
    race = start_without_card("cancelled_insertions")
    race.press("local", "Cancel")
    race.press("nani", "Cancel")
    race.finish(None)
    race.expect(len(race.events("insertion")) == 2, "an insertion after its end")
    return race


def card_after_cancelled_insertion():
    race = start_without_card("card_after_cancelled_insertion")
    race.press("nani", "Cancel")
    time.sleep(2.5)
    race.expect(race.steps("nani").count("insertion") == 1, "an insertion after its end")
    race.set_cards("nani", sequwitie)
    race.wait(lambda: race.windows("nani"), "the window of the plugged card")
    race.answer("nani", f"pin-{sequwitie}")
    race.touch("nani", "touch")
    race.finish(sequwitie)
    return race


def run(case):
    race = case()
    race.verify_secrecy()
    race.verify_processes()
    return case.__name__


cases = (
    key_here_alone,
    absent_card_there,
    busy_reader,
    two_cards_here,
    key_there_alone,
    card_in_both_machines,
    no_card_then_here,
    no_card_then_there,
    pressed_button_without_card,
    moved_card,
    machine_joins,
    machine_leaves,
    missing_link,
    lost_link,
    occupied_link,
    missed_touch,
    wrong_pin,
    expired_window,
    foreign_card,
    cancelled_windows,
    cancelled_insertions,
    card_after_cancelled_insertion,
)
with concurrent.futures.ThreadPoolExecutor(len(cases)) as executor:
    for name in executor.map(run, cases):
        print(f"signature_race: {name}", flush=True)
