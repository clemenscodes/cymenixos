import concurrent.futures
import os
import pathlib
import shutil
import socket
import subprocess
import tempfile
import time

program = os.environ["SIGNATURE_PROGRAM"]
token_library = os.environ["TOKEN_LIBRARY"]
progress_seconds = 80
matcha = "31861924"
sequwitie = "31631244"
foreign = "37955775"
titles = {matcha: "matcha", sequwitie: "sequwitie", foreign: "foreign"}
store = pathlib.Path("tokens").absolute()


def run(*words, **options):
    subprocess.run(words, check=True, stdout=subprocess.DEVNULL, **options)


def create_tokens():
    store.mkdir()
    configuration = pathlib.Path("tokens.conf")
    configuration.write_text(f"directories.tokendir = {store}\n")
    environment = {**os.environ, "SOFTHSM2_CONF": str(configuration.absolute())}
    for serial, title in titles.items():
        label = f"YubiKey PIV #{serial}"
        key, certificate = f"{title}.key", f"{title}.pem"
        run(
            *"openssl req -new -x509 -newkey rsa:2048 -nodes -days 36500".split(),
            *["-subj", f"/CN={title}", "-keyout", key, "-out", certificate],
            stderr=subprocess.DEVNULL,
        )
        words = ["softhsm2-util", "--init-token", "--free", "--label", label]
        run(*words, "--pin", f"pin{serial}", "--so-pin", "12345678", env=environment)
        words = ["softhsm2-util", "--import", key, "--token", label, "--label", title]
        run(*words, "--id", "02", "--pin", f"pin{serial}", env=environment)
        run("openssl", "x509", "-in", certificate, "-outform", "DER", "-out", "c.der")
        words = ["pkcs11-tool", "--module", token_library, "--token-label", label]
        words += ["--login", "--pin", f"pin{serial}", "--write-object", "c.der"]
        run(*words, "--type", "cert", "--id", "02", env=environment)


class Race:
    def __init__(self, name, count=1):
        self.name = name
        self.root = pathlib.Path(tempfile.mkdtemp())
        for directory in (
            "cards",
            "answers",
            "buttons",
            "touches",
            "occupied",
            "agent_starts",
            "runtime/gnupg",
            "runtime/p11-kit-remote/nani",
        ):
            (self.root / directory).mkdir(parents=True)
        (self.root / "journal").touch()
        forwarded_socket = socket.socket(socket.AF_UNIX)
        forwarded_socket.bind(str(self.root / "runtime/p11-kit-remote/nani/pkcs11"))
        shutil.copytree(store, self.root / "tokens")
        configuration = self.root / "tokens.conf"
        configuration.write_text(f"directories.tokendir = {self.root}/tokens\n")
        self.images = [self.root / f"image{index}.efi" for index in range(count)]
        for image in self.images:
            shutil.copyfile(os.environ["UNSIGNED_IMAGE"], image)

    def write(self, directory, machine, *lines):
        draft = self.root / f"draft-{directory}-{machine}"
        draft.write_text("".join(f"{line}\n" for line in lines))
        draft.rename(self.root / directory / machine)

    def set_cards(self, machine, *serials):
        self.write("cards", machine, *serials)

    def answer(self, machine, answer):
        self.write("answers", machine, answer)

    def touch(self, machine, outcome="touch"):
        self.write("touches", machine, outcome)

    def start(self, *options):
        environment = {
            **os.environ,
            "CARD_RUNTIME_DIRECTORY": str(self.root / "runtime"),
            "HOSTNAME": "amaru",
            "RACE_DIRECTORY": str(self.root),
            "SOFTHSM2_CONF": str(self.root / "tokens.conf"),
            "TMPDIR": str(self.root),
        }
        self.report = (self.root / "report").open("w+")
        certificates = ["--certificate", "matcha.pem", "--certificate", "sequwitie.pem"]
        self.process = subprocess.Popen(
            [program, "--key", "pkcs11:id=%02;type=private", *certificates]
            + [*options, "--"]
            + [str(image) for image in self.images],
            env=environment,
            stdout=self.report,
            stderr=self.report,
        )

    def start_update(self):
        self.update = self.root / "PK.auth"
        shutil.copyfile("PK.esl", self.update)
        self.images = [self.update]
        self.start("--variable", "PK", "--time", "2026-01-01 00:00:00")
        self.images = []

    def events(self, prefix):
        lines = (self.root / "journal").read_text().splitlines()
        return [line for line in lines if line.startswith(prefix)]

    def fail(self, description):
        print(f"error: image_signature: {self.name}: {description}")
        print("\n".join(self.events("")))
        print((self.root / "report").read_text(), flush=True)
        os._exit(1)

    def expect(self, condition, description):
        if not condition:
            self.fail(description)

    def wait(self, prefix, count=1):
        start = time.monotonic()
        while len(self.events(prefix)) < count:
            if self.process.poll() is not None:
                self.fail(f"ended before {count} of {prefix!r}")
            if time.monotonic() - start > progress_seconds:
                self.fail(f"missing: {count} of {prefix!r}")
            time.sleep(0.02)
        return self.events(prefix)[count - 1]

    def finish(self, serial):
        try:
            status = self.process.wait(progress_seconds)
        except subprocess.TimeoutExpired:
            self.fail("no end")
        if serial is None:
            self.expect(status != 0, "an end without an error")
        else:
            self.expect(status == 0, f"status {status}")
        for image in self.images:
            words = ["sbverify", "--cert", f"{titles[serial or matcha]}.pem", str(image)]
            verification = subprocess.run(words, capture_output=True)
            signed = verification.returncode == 0
            self.expect(signed == (serial is not None), f"the signature of {image.name}")

    def verify(self):
        time.sleep(0.2)
        pins = [f"pin{serial}".encode() for serial in titles]
        for path in self.root.rglob("*"):
            if path.is_file() and path.parent.name != "answers":
                content = path.read_bytes()
                self.expect(not any(pin in content for pin in pins), f"a pin in {path}")
        for directory in pathlib.Path("/proc").iterdir():
            if directory.name.isdigit():
                try:
                    environment = (directory / "environ").read_bytes()
                    state = (directory / "stat").read_text().rpartition(")")[2].split()
                except OSError:
                    continue
                remains = str(self.root).encode() in environment and state[0] != "Z"
                self.expect(not remains, "a process remains")


def local_card():
    race = Race("local_card")
    race.set_cards("local", matcha)
    race.set_cards("nani")
    race.start()
    window = race.wait("window local")
    race.expect("matcha+(31861924)+in+amaru%0A" in window, "the card here")
    window = race.wait("insertion nani")
    race.expect("matcha" not in window and "sequwitie" in window, "the absent card")
    race.answer("local", f"pin{matcha}")
    race.wait("blink local")
    race.touch("local")
    race.finish(matcha)
    race.expect(race.events("closed nani"), "the window there")
    race.expect(len(race.events("blink")) == 1, "more than one touch")
    return race


def card_there():
    race = Race("card_there")
    race.set_cards("local")
    race.set_cards("nani", sequwitie)
    race.start()
    window = race.wait("window nani")
    race.expect("sequwitie+(31631244)+in+nani%0A" in window, "the card there")
    race.answer("nani", f"pin{sequwitie}")
    race.wait("blink nani")
    race.touch("nani")
    race.finish(sequwitie)
    return race


def foreign_card():
    race = Race("foreign_card")
    race.set_cards("local", foreign, matcha)
    race.start()
    window = race.wait("window local")
    race.expect("foreign" not in window and foreign not in window, "the foreign card")
    race.answer("local", f"pin{matcha}")
    race.wait("blink local")
    race.touch("local")
    race.finish(matcha)
    race.expect(not race.events(f"login local {foreign}"), "a login there")
    race.expect(not race.events(f"refusal local {foreign}"), "a try of it")
    return race


def missed_touch():
    race = Race("missed_touch")
    race.set_cards("local", matcha)
    race.start()
    race.answer("local", f"pin{matcha}")
    race.wait("blink local")
    race.touch("local", "missed")
    race.wait("blink local", 2)
    race.touch("local")
    race.finish(matcha)
    race.expect(len(race.events("window local")) == 1, "a second pin")
    return race


def wrong_pin():
    race = Race("wrong_pin")
    race.set_cards("local", matcha)
    race.start()
    race.answer("local", "pin00000000")
    window = race.wait("window local", 2)
    race.expect("Tries+that+remain:+2" in window, "the tries that remain")
    race.expect(len(race.events("refusal")) == 1, "more than one try")
    race.answer("local", f"pin{matcha}")
    race.wait("blink local")
    race.touch("local")
    race.finish(matcha)
    return race


def awaited_card():
    race = Race("awaited_card")
    race.set_cards("local")
    race.start()
    window = race.wait("insertion local")
    race.expect("matcha+or+sequwitie" in window, "both cards")
    race.write("buttons", "local", "OK")
    race.wait("insertion local", 2)
    time.sleep(2.5)
    race.expect(not race.events("window"), "a request of a pin without a card")
    race.set_cards("local", sequwitie)
    window = race.wait("window local")
    race.expect("sequwitie+(31631244)+in+amaru%0A" in window, "the plugged card")
    race.expect(race.events("closed local"), "the insertion beside the plugged card")
    race.answer("local", f"pin{sequwitie}")
    race.wait("blink local")
    race.touch("local")
    race.finish(sequwitie)
    race.expect(len(race.events("window local")) == 1, "a second pin")
    return race


def several_images():
    race = Race("several_images", 3)
    race.set_cards("local", matcha)
    race.start()
    window = race.wait("window local")
    race.expect("3+times+in+all" in window, "the number of touches")
    race.answer("local", f"pin{matcha}")
    for count in range(1, 4):
        race.wait("blink local", count)
        race.touch("local")
    race.finish(matcha)
    race.expect(len(race.events("window local")) == 1, "a second pin")
    return race


def occupied_card():
    race = Race("occupied_card")
    race.set_cards("local", matcha)
    race.write("occupied", "local")
    race.start()
    window = race.wait("window local")
    race.expect("(31861924)+in+amaru%0A" in window, "the occupied card")
    race.write("occupied", "local")
    race.wait("release local", 2)
    race.answer("local", f"pin{matcha}")
    race.wait("blink local")
    race.touch("local")
    race.finish(matcha)
    race.expect(len(race.events("window local")) == 1, "a second window")
    return race


def returned_agent(name, signer_program):
    race = Race(name)
    race.set_cards("local", matcha)
    race.write("agent_starts", "local", signer_program)
    race.start()
    race.wait("window local")
    race.answer("local", f"pin{matcha}")
    race.wait("occupation local")
    race.wait("blink local")
    race.touch("local")
    race.finish(matcha)
    race.expect(len(race.events("window local")) == 1, "a second window")
    race.report.seek(0)
    race.expect("error:" not in race.report.read(), "an error of a card that is there")
    return race


def agent_before_login():
    return returned_agent("agent_before_login", "token-login")


def agent_before_signature():
    return returned_agent("agent_before_signature", "osslsigncode")


def cards_with_key():
    race = Race("cards_with_key")
    race.set_cards("local", matcha, sequwitie)
    race.set_cards("nani")
    race.start()
    window = race.wait("window local")
    serial = matcha if f"({matcha})" in window else sequwitie
    race.expect(f"({serial})+in+amaru%0A" in window, "the named card")
    time.sleep(2.5)
    race.expect(not race.events("insertion"), "a window for a card that is plugged in here")
    race.answer("local", f"pin{serial}")
    race.wait("blink local")
    race.touch("local")
    race.finish(serial)
    return race


def broken_forwarding():
    race = Race("broken_forwarding")
    race.set_cards("nani", sequwitie)
    race.set_cards("local")
    (race.root / "runtime/p11-kit-remote/nani/pkcs11").unlink()
    race.start()
    race.wait("insertion local")
    race.set_cards("local", matcha)
    race.answer("local", f"pin{matcha}")
    race.wait("blink local")
    race.touch("local")
    race.finish(matcha)
    race.expect(not race.events("window nani"), "a window without a way to the card")
    race.expect(not race.events("insertion nani"), "an insertion without a way to the card")
    return race


def key_update():
    race = Race("key_update")
    race.set_cards("local", matcha)
    race.start_update()
    window = race.wait("window local")
    race.expect("Secure+Boot+key+PK,+which+happens+once" in window, "the purpose")
    race.answer("local", f"pin{matcha}")
    race.wait("blink local")
    race.touch("local")
    race.finish(matcha)
    race.expect(len(race.events("blink")) == 1, "more than one touch")
    run(os.environ["UPDATE_VERIFICATION"], "PK.esl", "matcha.pem", str(race.update))
    return race


def cancelled_window():
    race = Race("cancelled_window")
    race.set_cards("local", matcha)
    race.start()
    race.answer("local", "ERR 83886179 cancelled")
    race.finish(None)
    return race


def cancelled_insertion():
    race = Race("cancelled_insertion")
    race.set_cards("local")
    race.start()
    race.write("buttons", "local", "ERR 83886179 cancelled")
    race.finish(None)
    race.expect(not race.events("window"), "a request of a pin without a card")
    return race


cases = (
    local_card,
    card_there,
    foreign_card,
    missed_touch,
    wrong_pin,
    awaited_card,
    several_images,
    occupied_card,
    agent_before_login,
    agent_before_signature,
    cards_with_key,
    broken_forwarding,
    key_update,
    cancelled_window,
    cancelled_insertion,
)


def run_case(case):
    case().verify()
    return case.__name__


create_tokens()
run("cert-to-efi-sig-list", "matcha.pem", "PK.esl")
with concurrent.futures.ThreadPoolExecutor(len(cases)) as executor:
    for case_name in executor.map(run_case, cases):
        print(f"image_signature: {case_name}", flush=True)
