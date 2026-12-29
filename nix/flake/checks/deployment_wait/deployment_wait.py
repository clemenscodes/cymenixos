import base64
import json
import os
import pathlib
import socket
import subprocess
import sys
import tempfile

command = os.environ["COMMAND"]
progress_seconds = 600
salt = base64.b64encode(b"s" * 32).decode()
hardware_address = "02:00:00:00:00:01"
source_key = "127.0.0.1 ssh-ed25519 source"
image_key = "127.0.0.1 ssh-ed25519 image"
endpoint_key = "127.0.0.1 ssh-ed25519 endpoint"
image_generation = "/nix/store/image"
report_prefix = "cymenixos: "
route_table = """\
Iface Destination Gateway Flags RefCnt Use Metric Mask MTU Window IRTT
cable 0000000A 00000000 0001 0 0 0 000000FF 0 0 0
"""


def answer(text=""):
    return {"complaint": None, "text": text}


def complaint(text):
    return {"complaint": text, "text": ""}


class Deployment:
    def __init__(self, name):
        self.name = name
        self.root = pathlib.Path(tempfile.mkdtemp())
        self.journal = self.root / "journal"
        self.journal.touch()
        self.time = self.root / "time"
        self.time.write_text("0\n")
        self.packets = self.root / "packets"
        self.routes = self.root / "routes"
        self.routes.write_text(route_table)
        self.flags = self.root / "flags"
        self.flags.write_text("0x1003\n")
        self.answers = self.root / "answers"
        self.runtime = self.root / "runtime"
        self.generation = self.root / "generation"
        self.image = self.root / "image"
        self.closure = self.root / "closure"
        for directory in (
            self.answers,
            self.runtime,
            self.generation,
            self.image / "start-closure",
            self.closure,
        ):
            directory.mkdir(parents=True)
        self.write_image()
        self.write_declaration(None)
        self.set_answers("presence", complaint("no system in memory"))
        self.set_answers("scan", answer(source_key), answer(image_key))
        self.set_answers("image", answer())
        self.set_answers("generation", answer(image_generation))
        self.set_answers("endpoint", answer(f"oro {salt}"))
        self.set_answers("admission", answer())
        self.set_answers("passphrase", "passphrase")

    def write_image(self):
        contents = {
            "memory.tar": "",
            "generation": image_generation,
            "start": "/nix/store/start/bin/start",
            "host-name": "oro-image",
            "host-key-path": "/etc/ssh/ssh_host_ed25519_key",
            "start-closure/store-paths": "",
        }
        for name, text in contents.items():
            (self.image / name).write_text(text)
        (self.closure / "store-paths").write_text("")
        (self.generation / "cymenixos").write_text("")

    def write_declaration(self, unlocking, disks=(), pools=()):
        declaration = {
            "root_pool": "system",
            "disks": disks,
            "pools": pools,
            "unlocking": unlocking,
            "root_layers": [],
            "boot_code": {
                "disk": None,
                "efi_system": None,
                "boot_tree": None,
                "boot_mount_point": "/",
            },
        }
        path = self.generation / "storage.json"
        path.write_text(json.dumps(declaration))

    def declare_unlocking(self):
        card = {
            "relying_party": "oro",
            "salt": salt,
            "card_fingerprints": {"alpha": "0000000000000000"},
        }
        self.write_declaration(
            {
                "tools": {},
                "key_source": None,
                "overhead": 0,
                "enrollment": {
                    "cards": [card],
                    "passphrase": None,
                    "firmware": None,
                    "addition": "/bin/addition",
                    "removal": "/bin/removal",
                },
                "remote_unlock": True,
            }
        )
        agent = self.runtime / "gnupg-remote/machine/S.gpg-agent"
        agent.parent.mkdir(parents=True)
        self.listener = socket.socket(socket.AF_UNIX)
        self.listener.bind(str(agent))
        self.listener.listen(16)

    def declare_disk(self):
        disk = {"role": "target", "serial": "ABSENT", "namespace": None}
        table = {"table": "gpt", "identifier": "A", "partitions": []}
        pool = {
            "name": "system",
            "roles": ["target"],
            "tables": [{"role": "target", "table": table}],
            "partitions": [],
        }
        self.write_declaration(None, [disk], [pool])

    def declare_wake(self):
        address = {
            "path": ["hardware_address"],
            "owner": "node",
            "value": hardware_address,
            "origin": "configuration",
        }
        wake = {
            "path": ["wake"],
            "owner": "node",
            "value": ["magic_packet"],
            "origin": "configuration",
        }
        node = {
            "key": "system.hardware.network_interfaces.(interface)",
            "path": [],
            "variant": "collection",
            "cardinality": None,
            "cost": None,
            "description": None,
            "settings": [],
            "collection": [],
            "adapters": [],
            "instances": [
                {
                    "entry_names": {"interface": "cable"},
                    "adapter": None,
                    "values": [address, wake],
                }
            ],
        }
        path = self.generation / "reference.json"
        path.write_text(json.dumps([node]))

    def set_answers(self, name, *sequence):
        path = self.answers / f"{name}.json"
        path.write_text(json.dumps(sequence))

    def run(self, *arguments):
        self.run_command(
            *["deploy", "oro", str(self.generation)],
            *["--image", str(self.image), "--closure", str(self.closure)],
            *arguments,
        )

    def run_command(self, *arguments):
        environment = {
            **os.environ,
            "ANSWER_DIRECTORY": str(self.answers),
            "EVENT_JOURNAL": str(self.journal),
            "HOME": str(self.root),
            "LD_PRELOAD": os.environ["SYSTEM_LIBRARY"],
            "PINENTRY_PROGRAM": os.environ["DIALOG_PROGRAM"],
            "PACKET_FILE": str(self.packets),
            "SIMULATED_FLAGS": str(self.flags),
            "SIMULATED_ROUTES": str(self.routes),
            "SIMULATED_TIME": str(self.time),
            "TMPDIR": str(self.root),
            "XDG_RUNTIME_DIR": str(self.runtime),
        }
        outcome = subprocess.run(
            [command, *arguments],
            env=environment,
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            timeout=progress_seconds,
        )
        self.output = outcome.stdout
        self.report = outcome.stderr
        self.status = outcome.returncode

    def fail(self, description):
        print(f"error: deployment_wait: {self.name}: {description}")
        print(f"status {self.status}")
        print(self.journal.read_text())
        print(self.output)
        print(self.report)
        sys.exit(1)

    def expect(self, reading, expectation, subject):
        if reading != expectation:
            self.fail(f"{subject}: {reading}, not {expectation}")

    def expect_status(self, expectation):
        self.expect(self.status, expectation, "status")

    def expect_text(self, *expectation):
        for text in expectation:
            if text not in self.report:
                self.fail(f"absent: {text}")

    def expect_reports(self, *expectation):
        reports = [
            line.removeprefix(report_prefix)
            for line in self.report.splitlines()
            if line.startswith(f"{report_prefix}deployment: ")
        ]
        lines = [f"deployment: {line}" for line in expectation]
        self.expect(reports, lines, "reports")

    def times(self, event):
        readings = []
        for line in self.journal.read_text().splitlines():
            seconds, _, name = line.partition(" ")
            if name.startswith(event):
                readings.append(int(seconds))
        return readings

    def expect_probes(self, event, *expectation):
        readings = self.times(event)
        start = readings[0] if readings else 0
        intervals = [seconds - start for seconds in readings]
        self.expect(intervals, list(expectation), f"times of {event}")


image_reports = [
    "image sent (0s)",
    "start program sent (0s)",
    "system in memory starts at the restart",
]
installation_reports = [
    "preparation present (0s)",
    "installed (0s)",
]


def wait_for_the_image():
    deployment = Deployment("the image answers after the source stopped")
    refusal = complaint("no route")
    deployment.set_answers(
        "scan",
        refusal,
        refusal,
        *[answer(source_key)] * 4,
        refusal,
    )
    deployment.set_answers("image", *[refusal] * 5, answer())
    deployment.run()
    deployment.expect_status(0)
    deployment.expect_probes("scan", 0, 2, 4, 4, 6, 8, 10)
    deployment.expect_probes("image", *range(0, 11, 2))
    deployment.expect_probes("generation", 0)
    deployment.expect_probes("reboot", 0)
    deployment.expect_reports(
        *image_reports,
        "running system stopped (6s)",
        "system in memory answers (10s)",
        *installation_reports,
    )


def wait_for_foreign_keys():
    deployment = Deployment("other host keys end the wait for the source")
    deployment.run()
    deployment.expect_status(0)
    deployment.expect_probes("scan", 0, 0)
    deployment.expect_reports(
        *image_reports,
        "running system stopped (0s)",
        "system in memory answers (0s)",
        *installation_reports,
    )


def scan_without_an_answer():
    deployment = Deployment("three scans without a key end the deployment")
    deployment.set_answers("scan", complaint("no route"))
    deployment.run()
    deployment.expect_status(1)
    deployment.expect_probes("scan", 0, 2, 4)
    deployment.expect_probes("image")
    deployment.expect_text(
        "image start",
        "ssh-keyscan: no host key: 127.0.0.1 port 22 "
        "(exit status: 255): no route",
    )


def source_that_never_stops():
    deployment = Deployment("a source that never stops ends the deployment")
    deployment.set_answers("scan", answer(source_key))
    deployment.run()
    deployment.expect_status(1)
    deployment.expect_probes("scan", 0, *range(0, 123, 2))
    deployment.expect_probes("image")
    deployment.expect_reports(*image_reports)
    deployment.expect_text(
        "image session",
        "start: the running system never stopped, "
        "so the system in memory did not start",
    )


def image_that_never_answers():
    deployment = Deployment("an image that never answers ends the deployment")
    deployment.set_answers("image", complaint("refused"))
    deployment.run()
    deployment.expect_status(1)
    deployment.expect_probes("image", *range(0, 603, 2))
    deployment.expect_probes("generation")
    deployment.expect_reports(*image_reports, "running system stopped (0s)")
    deployment.expect_text(
        "image session",
        "ssh: the system in memory never answered with its seeded key: "
        "exit status: 255: refused",
    )


def image_with_a_foreign_generation():
    deployment = Deployment("a source that restarted into itself is refused")
    deployment.set_answers("generation", answer("/nix/store/source"))
    deployment.run()
    deployment.expect_status(1)
    deployment.expect_probes("cymenixos install")
    deployment.expect_reports(*image_reports, "running system stopped (0s)")
    deployment.expect_text(
        "start: the machine started /nix/store/source instead of the system "
        f"in memory {image_generation}, so its running system restarted into "
        "itself; nothing was installed",
    )


def image_present():
    deployment = Deployment("an image that already runs is not started")
    deployment.set_answers("presence", answer(image_generation))
    deployment.run()
    deployment.expect_status(0)
    deployment.expect_probes("scan", 0)
    deployment.expect_probes("image")
    deployment.expect_reports(*installation_reports)


def unlocking_deployment(name):
    deployment = Deployment(name)
    deployment.set_answers("presence", answer(image_generation))
    deployment.set_answers("scan", answer(image_key), answer(endpoint_key))
    deployment.declare_unlocking()
    return deployment


endpoint_wait = "waits for the endpoint of the unlocking after the restart"
endpoint_silence = "the endpoint does not answer yet:"
admission_wait = "waits for the system of oro to admit root"
unlocking_reports = [
    "cards of oro reachable",
    *installation_reports,
    endpoint_wait,
]


def wait_for_the_endpoint():
    deployment = unlocking_deployment("the endpoint and the system answer")
    deployment.set_answers(
        "endpoint",
        complaint("first line\nno route"),
        complaint("second line\nno route"),
        complaint("refused"),
        complaint(""),
        answer(),
        complaint("refused"),
        answer(f"oro {salt}"),
    )
    deployment.set_answers(
        "admission", complaint("nologin"), complaint("nologin"), answer()
    )
    deployment.run("--partial-cards")
    deployment.expect_status(0)
    deployment.expect_probes("endpoint", *range(0, 13, 2))
    deployment.expect_probes("unlock", 0)
    deployment.expect_probes("admission", 0, 2, 4)
    deployment.expect_probes("shell", 0)
    deployment.expect_reports(
        *unlocking_reports,
        f"{endpoint_silence} no route",
        f"{endpoint_silence} refused",
        f"{endpoint_silence} refused",
        "endpoint answers (12s)",
        admission_wait,
        "system answers (4s)",
    )


def endpoint_that_never_answers():
    deployment = unlocking_deployment("an endpoint that never answers")
    deployment.set_answers("endpoint", complaint("first line\nrefused"))
    deployment.run("--partial-cards")
    deployment.expect_status(1)
    deployment.expect_probes("endpoint", *range(0, 900, 2))
    deployment.expect_probes("unlock")
    deployment.expect_reports(
        *unlocking_reports, f"{endpoint_silence} refused"
    )
    deployment.expect_text(
        "endpoint", "ssh: no endpoint answered: first line\nrefused"
    )


def system_that_admits_nobody():
    deployment = unlocking_deployment("a system that admits nobody")
    deployment.set_answers("admission", complaint("nologin"))
    deployment.run("--partial-cards")
    deployment.expect_status(1)
    deployment.expect_probes("admission", *range(0, 301, 2))
    deployment.expect_probes("shell")
    deployment.expect_reports(
        *unlocking_reports, "endpoint answers (0s)", admission_wait
    )
    deployment.expect_text("shell", "ssh: the system admits nobody: nologin")


def endpoint_without_a_name():
    deployment = unlocking_deployment("an endpoint whose name is gone")
    deployment.run("--partial-cards")
    deployment.expect_status(0)
    deployment.expect(len(deployment.times("scan")), 2, "count of scans")
    deployment.expect_probes("endpoint", 0)
    deployment.expect_probes("answering address", 0)


def image_that_still_answers():
    deployment = unlocking_deployment("an image that still answers")
    deployment.set_answers(
        "scan", *[answer(image_key)] * 3, answer(endpoint_key)
    )
    deployment.run("--partial-cards")
    deployment.expect_status(0)
    _, *waits = deployment.times("scan")
    start = waits[0]
    deployment.expect(
        waits, [start, start + 2, start + 4], "times of scan in the wait"
    )
    deployment.expect(
        deployment.times("endpoint"), [start + 4], "times of endpoint"
    )
    deployment.expect_reports(
        *unlocking_reports,
        f"{endpoint_silence} the system in memory still runs",
        "endpoint answers (4s)",
        admission_wait,
        "system answers (0s)",
    )


def image_present_without_a_scan():
    deployment = unlocking_deployment("an image whose address stays unknown")
    deployment.set_answers("scan", complaint("no route"))
    deployment.run("--partial-cards")
    deployment.expect_status(0)
    deployment.expect_probes("endpoint", 0)
    deployment.expect_probes("answering address")
    deployment.expect_text(
        "deployment: the address of oro is unknown, so its endpoint is "
        "reached by its name alone: ssh-keyscan: no host key: "
        "127.0.0.1 port 22 (exit status: 255): no route"
    )


def passphrase_that_differs():
    deployment = unlocking_deployment("a passphrase that differs")
    deployment.set_answers("passphrase", "first", "second", "passphrase")
    deployment.run("--partial-cards")
    deployment.expect_status(0)
    deployment.expect(
        len(deployment.times("passphrase")), 5, "requests of a passphrase"
    )
    deployment.expect(
        len(deployment.times("passphrase The two passphrases differed.")),
        1,
        "requests after a difference",
    )
    deployment.expect_text("the two passphrases differ; it asks again")


def cold_deployment(name):
    deployment = Deployment(name)
    deployment.set_answers("presence", answer(image_generation))
    deployment.declare_wake()
    return deployment


def wait_for_the_power_off():
    deployment = cold_deployment("a cold start waits for the power off")
    refusal = complaint("no route")
    deployment.set_answers("scan", *[answer(image_key)] * 4, refusal)
    deployment.run("--cold-start")
    deployment.expect_status(0)
    packet = "ff" * 6 + hardware_address.replace(":", "") * 16
    deployment.expect(
        deployment.packets.read_text().splitlines(),
        [packet] * 3,
        "magic packets",
    )
    deployment.expect_probes("poweroff", 0)
    deployment.expect_probes("scan", 0, 0, 2, 4, 6)
    deployment.expect_reports(
        *installation_reports,
        "system in memory stopped (6s)",
        "machine powered off (21s)",
    )


def image_that_never_powers_off():
    deployment = cold_deployment("an image that never powers off")
    deployment.set_answers("scan", answer(image_key))
    deployment.run("--cold-start")
    deployment.expect_status(1)
    deployment.expect_probes("scan", 0, *range(0, 123, 2))
    deployment.expect_reports(*installation_reports)
    deployment.expect_text(
        "power off", "power off: the system in memory never stopped answering"
    )


def disk_that_never_appears():
    deployment = Deployment("a disk that never appears")
    deployment.declare_disk()
    deployment.run_command("migrate", str(deployment.generation), "--report")
    deployment.expect_status(1)
    deployment.expect(deployment.time.read_text(), "15\n", "seconds")
    deployment.expect_text(
        "disk finder",
        "serial ABSENT: no disk in /dev/disk/by-id (15s)",
    )


for case in (
    wait_for_the_image,
    wait_for_foreign_keys,
    scan_without_an_answer,
    source_that_never_stops,
    image_that_never_answers,
    image_with_a_foreign_generation,
    image_present,
    endpoint_without_a_name,
    image_that_still_answers,
    image_present_without_a_scan,
    wait_for_the_endpoint,
    endpoint_that_never_answers,
    system_that_admits_nobody,
    passphrase_that_differs,
    wait_for_the_power_off,
    image_that_never_powers_off,
    disk_that_never_appears,
):
    case()
    print(f"deployment_wait: {case.__name__}", flush=True)
