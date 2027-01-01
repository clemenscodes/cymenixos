import os
import pathlib
import re
import subprocess
import sys
import tempfile
import time

program = os.environ["SIGNATURE_PROGRAM"]
progress_seconds = 10
absent_serial = "D2760001240100000006318619240000"
serial = "D2760001240100000006316312440000"
serials = ":%0A%0A  31 631 244%0A  31 861 924%0A"
insertion = f"SETDESC Please insert the card with serial number{serials}"
german_insertion = (
    "SETDESC Bitte legen Sie die Karte mit der folgenden Seriennummer ein" + serials
)


class Machine:
    def __init__(self, name, locale):
        self.name = name
        self.locale = locale
        self.root = pathlib.Path(tempfile.mkdtemp())
        (self.root / "journal").touch()
        self.source = self.create_home("source")
        self.gpg("source", "--quick-gen-key", "--passphrase", "", "test", "ed25519", "sign")
        listing = self.gpg("source", "--with-colons", "--with-keygrip", "-K")
        self.grip = re.search(r"^grp:+([0-9A-F]{40}):", listing, re.M)[1]
        self.key = re.search(r"^fpr:+([0-9A-F]{40}):", listing, re.M)[1]
        (self.root / "grip").write_text(self.grip)
        self.gpg("source", "--export", "--output", str(self.root / "key"))
        home = self.create_home(".gnupg")
        (home / "gpg-agent.conf").write_text(
            f"pinentry-program {os.environ['AGENT_PINENTRY']}\n"
            f"scdaemon-program {os.environ['READER_PROGRAM']}\n"
        )
        self.gpg(".gnupg", "--import", str(self.root / "key"))
        self.write_stub(home)

    def create_home(self, name):
        home = self.root / name
        home.mkdir(mode=0o700)
        return home

    def environment(self, name):
        return {
            **os.environ,
            "GNUPGHOME": str(self.root / name),
            "HOME": str(self.root),
            "LANG": self.locale,
            "INSERTION_DIRECTORY": str(self.root),
            "TMPDIR": str(self.root),
            "XDG_RUNTIME_DIR": str(self.root / "runtime"),
        }

    def run(self, home, *words):
        return subprocess.run(
            words, env=self.environment(home), check=True, stdout=subprocess.PIPE, text=True
        ).stdout

    def gpg(self, home, *words):
        return self.run(home, "gpg", "--batch", "--pinentry-mode", "loopback", *words)

    def write_stub(self, home):
        source = self.source / "private-keys-v1.d" / f"{self.grip}.key"
        point = re.search(r"\(q #([0-9A-F]+)#\)", source.read_text().replace("\n ", ""))[1]
        stubs = home / "private-keys-v1.d"
        stubs.mkdir(mode=0o700, exist_ok=True)
        (stubs / f"{self.grip}.key").write_text(
            f"Token: {serial} OPENPGP.1 - 31+631+244\n"
            f"Token: {absent_serial} OPENPGP.1 - 31+861+924\n"
            "Key: (shadowed-private-key (ecc (curve Ed25519)(flags eddsa)\n"
            f" (q #{point}#)(shadowed t1-v1 (#{serial}# OPENPGP.1))))\n"
        )

    def sign(self):
        self.report = (self.root / "report").open("w+")
        process = subprocess.Popen(
            [program, "--status-fd=2", "-bsau", self.key],
            env=self.environment(".gnupg"),
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=self.report,
        )
        process.stdin.write(b"payload\n")
        process.stdin.close()
        process.stdin = None
        return process

    def texts(self):
        lines = (self.root / "journal").read_text().splitlines()
        return [line.split(" ", 2)[2] for line in lines]

    def reply(self, request, text):
        draft = self.root / "draft"
        draft.write_text(text)
        draft.rename(self.root / f"reply-{request}")

    def expect(self, condition, description):
        if not condition:
            print(f"error: card_insertion: {self.name}: {description}")
            print((self.root / "journal").read_text())
            print((self.root / "report").read_text())
            sys.exit(1)

    def wait(self, text):
        start = time.monotonic()
        while text not in self.texts():
            self.expect(time.monotonic() - start < progress_seconds, f"missing: {text}")
            time.sleep(0.02)

    def end(self):
        for home in (".gnupg", "source"):
            self.run(home, "gpgconf", "--kill", "all")
        print(f"card_insertion: {self.name}", flush=True)


def inserted_card():
    machine = Machine("inserted_card", "C.UTF-8")
    process = machine.sign()
    machine.wait("CONFIRM")
    machine.expect(insertion in machine.texts(), "another window")
    time.sleep(2.5)
    machine.expect("GETPIN" not in machine.texts(), "a field without a card")
    machine.reply("CONFIRM", "OK")
    while machine.texts().count("CONFIRM") < 2:
        machine.expect(process.poll() is None, "no second insertion")
        time.sleep(0.02)
    machine.expect("GETPIN" not in machine.texts(), "a field without a card")
    (machine.root / "card").touch()
    machine.wait("GETPIN")
    machine.reply("GETPIN", "D 123456\nOK")
    signature, _ = process.communicate(timeout=progress_seconds)
    machine.expect(process.returncode == 0, "no signature")
    (machine.root / "signature").write_bytes(signature)
    (machine.root / "payload").write_bytes(b"payload\n")
    words = [str(machine.root / name) for name in ("signature", "payload")]
    machine.gpg("source", "--verify", *words)
    machine.expect(machine.texts().count("CONFIRM") == 2, "a third insertion")
    machine.expect(machine.texts().count("GETPIN") == 1, "a second request of the pin")
    machine.end()


def cancelled_insertion():
    machine = Machine("cancelled_insertion", "de_DE.UTF-8")
    process = machine.sign()
    machine.wait("CONFIRM")
    machine.expect(german_insertion in machine.texts(), "another language")
    machine.reply("CONFIRM", "ERR 83886179 Operation cancelled <Pinentry>")
    signature, _ = process.communicate(timeout=progress_seconds)
    machine.expect(process.returncode != 0 and not signature, "a signature")
    machine.expect("GETPIN" not in machine.texts(), "a field without a card")
    machine.end()


inserted_card()
cancelled_insertion()
