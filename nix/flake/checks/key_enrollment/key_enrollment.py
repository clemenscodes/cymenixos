import concurrent.futures
import os
import pathlib
import re
import select
import shutil
import subprocess
import sys
import tempfile
import time
import uuid

progress_seconds = 90
owner = "6f1c3b8e-2d4a-4e5b-9c7d-0a8e1f2b3c4d"
digest_type = "c1c41626-504c-4092-aca9-41f936934328"
firmware = pathlib.Path(os.environ["FIRMWARE"])
keys = pathlib.Path("keys").absolute()
menu = """serial --unit=0
terminal_output serial
set timeout=0
menuentry "system" {
search --set=drive1 --fs-uuid AAAA-BBBB
  linux ($drive1)//kernels/kernel console=ttyS0 panic=-1 PARAMETER
  initrd ($drive1)//kernels/initrd
}
"""


def run(*words, **options):
    result = subprocess.run(
        words, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, **options
    )
    if result.returncode != 0:
        sys.exit(f"error: key_enrollment: {words[0]}: {result.stdout}")
    return result.stdout


def create_keys():
    keys.mkdir()
    for name in ("db", "KEK", "PK", "foreign"):
        key, certificate = keys / f"{name}.key", keys / f"{name}.pem"
        run(
            *"openssl req -new -x509 -newkey rsa:2048 -nodes -days 36500".split(),
            *["-subj", f"/CN={name}", "-keyout", key, "-out", certificate],
        )
        run("cert-to-efi-sig-list", "-g", owner, certificate, keys / f"{name}.esl")
    for signer, update in (("PK", "PK.auth"), ("foreign", "foreign.auth")):
        run(
            *["sign-efi-sig-list", "-t", "2026-01-01 00:00:00"],
            *["-k", keys / f"{signer}.key", "-c", keys / f"{signer}.pem"],
            *["PK", keys / "PK.esl", keys / update],
        )


def digest_entry(digest):
    size = 16 + 32
    header = uuid.UUID(digest_type).bytes_le
    header += (28 + size).to_bytes(4, "little") + bytes(4)
    header += size.to_bytes(4, "little")
    return header + uuid.UUID(owner).bytes_le + bytes.fromhex(digest)


class Guest:
    def __init__(self, name):
        self.name = name
        self.root = pathlib.Path(tempfile.mkdtemp())
        self.variables = self.root / "variables"
        shutil.copyfile(firmware / "OVMF_VARS.fd", self.variables)
        (self.root / "module_state").mkdir()

    def create_initrd(self, target, digests, platform_file):
        directory = self.root / "initrd"
        shutil.rmtree(directory, ignore_errors=True)
        lists = directory / "lists"
        lists.mkdir(parents=True)
        entries = b"".join(digest_entry(digest) for digest in digests)
        (lists / "db.esl").write_bytes((keys / "db.esl").read_bytes() + entries)
        shutil.copyfile(keys / "KEK.esl", lists / "KEK.esl")
        shutil.copyfile(keys / platform_file, lists / f"PK{pathlib.Path(platform_file).suffix}")
        shutil.copyfile(keys / "db.pem", lists / "db.pem")
        shutil.copyfile(self.root / "loader.efi", lists / "loader.efi")
        names = ["lists", *(f"lists/{path.name}" for path in lists.iterdir())]
        archive = subprocess.run(
            ["cpio", "--create", "--format=newc", "--quiet"],
            input="".join(f"{name}\n" for name in names).encode(),
            cwd=directory,
            stdout=subprocess.PIPE,
            check=True,
        ).stdout
        target.write_bytes(pathlib.Path(os.environ["GUEST_INITRD"]).read_bytes())
        with target.open("ab") as initrd:
            initrd.write(bytes(-target.stat().st_size % 512) + archive)

    def create_disk(self, digests, platform_file, signer, checked_signer, parameter):
        files = self.root / "files"
        shutil.rmtree(files, ignore_errors=True)
        for directory in ("EFI/BOOT", "EFI/fortnite", "grub", "kernels"):
            (files / directory).mkdir(parents=True)
        shutil.copyfile(os.environ["KERNEL"], files / "kernels/kernel")
        menu_file = files / "grub/grub.cfg"
        menu_file.write_text(menu.replace("PARAMETER", parameter))
        sample = self.root / "sample.efi"
        shutil.copyfile(files / "kernels/kernel", files / "kernels/initrd")
        run(os.environ["IMAGE_PROGRAM"], menu_file, files, sample)
        self.sign(sample, self.root / "loader.efi", checked_signer)
        self.create_initrd(files / "kernels/initrd", digests, platform_file)
        shutil.copyfile(files / "kernels/initrd", files / "EFI/fortnite/initrd.img")
        self.sign(files / "kernels/kernel", files / "EFI/fortnite/kernel.efi", "db")
        image = self.root / "image.efi"
        run(os.environ["IMAGE_PROGRAM"], menu_file, files, image)
        self.sign(image, files / "EFI/BOOT/BOOTX64.EFI", signer)
        partition, disk = self.root / "partition", self.root / "disk"
        disk.unlink(missing_ok=True)
        run("truncate", "--size=398M", partition)
        run("mkfs.vfat", "-F", "32", "-i", "AAAABBBB", partition)
        run("mcopy", "-s", "-i", partition, *files.iterdir(), "::")
        run("truncate", "--size=400M", disk)
        run("sgdisk", "-n", "1:2048:0", "-t", "1:ef00", disk)
        with disk.open("r+b") as target:
            target.seek(1 << 20)
            target.write(partition.read_bytes())
        partition.unlink()

    def sign(self, image, target, signer):
        words = ["sbsign", "--key", keys / f"{signer}.key"]
        run(*words, "--cert", keys / f"{signer}.pem", "--output", target, image)

    def start(
        self,
        digests=(),
        platform_file="PK.auth",
        signer="db",
        checked_signer="db",
        parameter="",
    ):
        self.create_disk(digests, platform_file, signer, checked_signer, parameter)
        module_socket = self.root / "module"
        run(
            *["swtpm", "socket", "--tpm2", "--daemon", "--terminate"],
            *["--tpmstate", f"dir={self.root}/module_state"],
            *["--ctrl", f"type=unixio,path={module_socket}"],
        )
        machine = subprocess.Popen(
            [
                *"qemu-system-x86_64 -machine q35,smm=on,accel=kvm -cpu host".split(),
                *"-m 2048 -display none -monitor none -serial stdio".split(),
                *["-global", "driver=cfi.pflash01,property=secure,value=on"],
                "-drive",
                f"if=pflash,format=raw,readonly=on,file={firmware}/OVMF_CODE.fd",
                *["-drive", f"if=pflash,format=raw,file={self.variables}"],
                *["-drive", f"file={self.root}/disk,format=raw,if=virtio"],
                *["-nic", "user,model=virtio-net-pci"],
                *["-chardev", f"socket,id=module,path={module_socket}"],
                *["-tpmdev", "emulator,id=module,chardev=module"],
                *["-device", "tpm-crb,tpmdev=module"],
            ],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
        )
        output = b""
        start = time.monotonic()
        while time.monotonic() - start < progress_seconds:
            if select.select([machine.stdout], [], [], 0.2)[0]:
                piece = os.read(machine.stdout.fileno(), 65536)
                if not piece:
                    break
                output += piece
            if b"Access Denied" in output or b"Security Violation" in output:
                break
        machine.kill()
        machine.wait()
        self.text = re.sub(rb"\x1b\[[0-9;=?]*[A-Za-z]|\r", b"", output).decode(
            errors="replace"
        )

    def expect(self, *texts, absent=()):
        missing = [text for text in texts if text not in self.text]
        present = [text for text in absent if text in self.text]
        if missing or present:
            print(f"error: key_enrollment: {self.name}: no {missing}, but {present}")
            print(self.text[-3500:], flush=True)
            os._exit(1)

    def expect_refusal(self, reason):
        self.expect(
            "guest: before SetupMode 1",
            reason,
            "nothing is written",
            "guest: after SetupMode 1",
            "guest: end 1",
            absent=["the firmware is in Setup Mode, so"],
        )

    def read_drivers(self):
        self.start()
        self.expect_refusal("db lacks the digest of a driver")
        reason = self.text.split("brings with it:")[1].splitlines()[0]
        digests = re.findall(r"\b[0-9a-f]{64}\b", reason)
        if not digests:
            self.expect("a digest in the refusal")
        return digests


def declared_keys():
    guest = Guest("declared_keys")
    digests = guest.read_drivers()
    guest.start(digests)
    guest.expect(
        "guest: before SetupMode 1",
        "db, KEK and PK are written",
        "guest: after SetupMode 0",
        "guest: end 0",
    )
    guest.start(digests)
    guest.expect(
        "guest: before SetupMode 0",
        "guest: before SecureBoot 1",
        "guest: end 0",
        absent=["are written"],
    )
    guest.start(digests, signer="foreign")
    guest.expect(absent=["guest: before", "grub: menu"])


def restart_into_fortnite():
    guest = Guest("restart_into_fortnite")
    digests = guest.read_drivers()
    guest.start(digests, parameter="restart_case")
    guest.expect(
        "guest: before SetupMode 1",
        "the machine restarts once into Fortnite",
        "guest: Fortnite started by the firmware",
        "guest: before SetupMode 0",
        "guest: before SecureBoot 1",
        "guest: end 0",
        absent=["guest: reason"],
    )
    if guest.text.count("guest: restart\n") != 1:
        guest.expect("exactly one restart")


def restart_refusal(name, reason, digests_presence=True, parameter=""):
    guest = Guest(name)
    digests = guest.read_drivers() if digests_presence else ()
    guest.start(digests, parameter=f"restart_case {parameter}")
    guest.expect(
        "guest: before SetupMode 1",
        "guest: reason",
        reason,
        "guest: end 1",
        absent=["guest: restart", "guest: Fortnite"],
    )


def restart_after_mark():
    restart_refusal(
        "restart_after_mark", "restarted for them before", parameter="restart_mark"
    )


def restart_without_entry():
    restart_refusal(
        "restart_without_entry", "no entry BootED00", parameter="entry_absence"
    )


def restart_without_digest():
    restart_refusal(
        "restart_without_digest", "lacks the digest", digests_presence=False
    )


def foreign_update():
    guest = Guest("foreign_update")
    digests = guest.read_drivers()
    guest.start(digests, platform_file="foreign.auth")
    guest.expect("guest: after SetupMode 1", "guest: end 1", absent=["are written and read back"])
    guest.start(digests)
    guest.expect("db already has", "guest: after SetupMode 0", "guest: end 0")


def temporary_key():
    guest = Guest("temporary_key")
    digests = guest.read_drivers()
    guest.start(digests, platform_file="PK.esl")
    guest.expect("guest: after SetupMode 1", "guest: end 1")


def late_setup_mode():
    guest = Guest("late_setup_mode")
    digests = guest.read_drivers()
    guest.start(digests, parameter="restart_case late_setup_mode")
    guest.expect(
        "the machine restarts once into Fortnite",
        "guest: Fortnite started by the firmware",
        "guest: before SecureBoot 1",
        "guest: end 0",
        absent=["guest: reason"],
    )
    guest.start(digests, parameter="restart_case late_setup_mode")
    guest.expect(
        "guest: reason",
        "although it has the declared PK; nothing is written",
        "guest: end 1",
        absent=["guest: restart", "are written and read back"],
    )


def foreign_loader():
    guest = Guest("foreign_loader")
    guest.start(checked_signer="foreign")
    guest.expect_refusal("no certificate of db verifies")


def factory_provision():
    guest = Guest("factory_provision")
    guest.start(parameter="factory_provision")
    guest.expect_refusal("Factory Key Provision is on")


cases = (
    declared_keys,
    foreign_update,
    temporary_key,
    late_setup_mode,
    foreign_loader,
    factory_provision,
    restart_into_fortnite,
    restart_after_mark,
    restart_without_entry,
    restart_without_digest,
)


def run_case(case):
    case()
    return case.__name__


create_keys()
with concurrent.futures.ThreadPoolExecutor(len(cases)) as executor:
    for case_name in executor.map(run_case, cases):
        print(f"key_enrollment: {case_name}", flush=True)
