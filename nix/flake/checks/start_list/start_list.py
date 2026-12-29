import concurrent.futures
import os
import pathlib
import re
import select
import shutil
import subprocess
import sys
import time

progress_seconds = 90
silence_seconds = 6
owner = "11111111-2222-3333-4444-555555555555"
firmware = pathlib.Path(os.environ["FIRMWARE"])
parameters = "console=ttyS0 panic=-1 note=listed"
menu = """serial --unit=0
terminal_output console serial
terminal_input console serial
set timeout=3
submenu "generations" --class submenu {
menuentry "system" --class nixos {
search --set=drive1 --fs-uuid AAAA-BBBB
  linux ($drive1)//kernels/KERNEL PARAMETERS
  initrd ($drive1)//kernels/initrd
}
}
"""


def run(*words, **options):
    result = subprocess.run(
        words, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, **options
    )
    if result.returncode != 0:
        sys.exit(f"error: start_list: {words[0]}: {result.stdout}")
    return result.stdout


def create_key():
    run(
        *"openssl req -new -x509 -newkey rsa:2048 -nodes -keyout key.pem".split(),
        *"-out certificate.pem -days 36500 -subj /CN=start_list".split(),
    )


class Guest:
    def __init__(self, name, kernel="new", secure=True):
        self.name = name
        self.secure = secure
        self.root = pathlib.Path(name).absolute()
        self.files = self.root / "files"
        for directory in ("EFI/BOOT", "grub", "kernels"):
            (self.files / directory).mkdir(parents=True)
        for title, variable in (
            ("new", "NEW_KERNEL"),
            ("old", "OLD_KERNEL"),
            ("initrd", "GUEST_INITRD"),
        ):
            shutil.copyfile(os.environ[variable], self.files / "kernels" / title)
        self.menu = self.files / "grub/grub.cfg"
        text = menu.replace("KERNEL", kernel).replace("PARAMETERS", parameters)
        self.menu.write_text(text)

    def create_image(self, menu_file, title="image.efi"):
        image = self.root / title
        run(os.environ["IMAGE_PROGRAM"], str(menu_file), str(self.files), str(image))
        return image

    def sign(self, image):
        program = self.files / "EFI/BOOT/BOOTX64.EFI"
        words = "sbsign --key key.pem --cert certificate.pem --output"
        run(*words.split(), str(program), str(image))

    def append(self, path):
        with (self.files / path).open("ab") as changed_file:
            changed_file.write(b"x")

    def create_disk(self):
        partition = self.root / "partition"
        disk = self.root / "disk"
        run("truncate", "--size=198M", str(partition))
        run("mkfs.vfat", "-F", "32", "-i", "AAAABBBB", str(partition))
        directories = [str(path) for path in self.files.iterdir()]
        run("mcopy", "-s", "-i", str(partition), *directories, "::")
        run("truncate", "--size=200M", str(disk))
        run("sgdisk", "-n", "1:2048:0", "-t", "1:ef00", str(disk))
        with disk.open("r+b") as target:
            target.seek(1 << 20)
            target.write(partition.read_bytes())
        partition.unlink()

    def create_variables(self):
        variables = self.root / "variables"
        source = firmware / "OVMF_VARS.fd"
        shutil.copyfile(source, variables)
        if self.secure:
            certificate = [owner, "certificate.pem"]
            run(
                *["virt-fw-vars", "--input", str(source), "--output", str(variables)],
                *["--set-pk", *certificate, "--add-kek", *certificate],
                *["--add-db", *certificate, "--sb"],
            )

    def start(self, key=""):
        self.create_disk()
        self.create_variables()
        machine = subprocess.Popen(
            [
                *"qemu-system-x86_64 -machine q35,smm=on,accel=kvm -cpu host".split(),
                *"-m 2048 -display none -net none -no-reboot -monitor none".split(),
                *"-serial stdio".split(),
                *["-global", "driver=cfi.pflash01,property=secure,value=on"],
                "-drive",
                f"if=pflash,format=raw,readonly=on,file={firmware}/OVMF_CODE.fd",
                *["-drive", f"if=pflash,format=raw,file={self.root}/variables"],
                *["-drive", f"file={self.root}/disk,format=raw,if=virtio"],
            ],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
        )
        self.output = b""
        start = arrival = time.monotonic()
        while time.monotonic() - start < progress_seconds:
            if select.select([machine.stdout], [], [], 0.2)[0]:
                piece = os.read(machine.stdout.fileno(), 65536)
                if not piece:
                    break
                self.output += piece
                arrival = time.monotonic()
            if key and b"generations" in self.output:
                machine.stdin.write(key.encode())
                machine.stdin.flush()
                key = ""
            silence = time.monotonic() - arrival > silence_seconds
            if silence and b"grub: menu" in self.output:
                break
        machine.kill()
        machine.wait()
        self.text = re.sub(rb"\x1b\[[0-9;=?]*[A-Za-z]", b"", self.output).decode(
            errors="replace"
        )

    def expect(self, present, *absent):
        absence = [text for text in absent if text in self.text]
        if present not in self.text or absence:
            print(f"error: start_list: {self.name}: {present!r} without {absent}")
            print(self.text[-3000:], flush=True)
            os._exit(1)


started = "guest: started"
refused = "the signed list has no such"
closed = "access denied"


def listed_system(name, **options):
    guest = Guest(name, **options)
    guest.sign(guest.create_image(guest.menu))
    guest.start()
    state = "enabled" if guest.secure else "disabled"
    guest.expect(f"Secure boot {state}", refused)
    guest.expect(f"{parameters}", refused)
    guest.expect(started, refused)


def new_kernel():
    listed_system("new_kernel")


def old_kernel():
    listed_system("old_kernel", kernel="old")


def secure_boot_off():
    listed_system("secure_boot_off", secure=False)


def changed_file(name, path):
    guest = Guest(name)
    guest.sign(guest.create_image(guest.menu))
    guest.append(path)
    guest.start()
    guest.expect(refused, started, "Linux version")


def changed_kernel():
    changed_file("changed_kernel", "kernels/new")


def changed_initrd():
    changed_file("changed_initrd", "kernels/initrd")


def unlisted_entry(name, before, after):
    guest = Guest(name)
    text = guest.menu.read_text()
    image = guest.create_image(guest.menu)
    program = image.read_bytes()
    changed_text = text.replace(before, after)
    if program.count(text.encode()) != 1 or len(changed_text) != len(text):
        sys.exit(f"error: start_list: {name}: the menu is not in the image")
    image.write_bytes(program.replace(text.encode(), changed_text.encode()))
    guest.sign(image)
    guest.start()
    guest.expect(refused, started, "Linux version")


def unlisted_kernel():
    unlisted_entry("unlisted_kernel", "kernels/new", "kernels/old")


def unlisted_parameters():
    unlisted_entry("unlisted_parameters", "note=listed", "init=/shell")


def changed_menu():
    guest = Guest("changed_menu")
    guest.sign(guest.create_image(guest.menu))
    guest.menu.write_text(guest.menu.read_text().replace("note=listed", "init=/x"))
    guest.start()
    guest.expect(f"with BOOT_IMAGE=(hd0,gpt1)//kernels/new {parameters}", "init=/x")


def closed_editor():
    guest = Guest("closed_editor")
    guest.sign(guest.create_image(guest.menu))
    guest.start(key="e")
    guest.expect(closed, "setparams")


def closed_console():
    guest = Guest("closed_console")
    guest.sign(guest.create_image(guest.menu))
    guest.start(key="c")
    guest.expect(closed, "grub>")


def equal_images():
    guest = Guest("equal_images")
    first = guest.create_image(guest.menu, "first.efi")
    time.sleep(2)
    second = guest.create_image(guest.menu, "second.efi")
    if first.read_bytes() != second.read_bytes():
        sys.exit("error: start_list: equal_images: the images differ")


cases = (
    new_kernel,
    old_kernel,
    secure_boot_off,
    changed_kernel,
    changed_initrd,
    unlisted_kernel,
    unlisted_parameters,
    changed_menu,
    closed_editor,
    closed_console,
    equal_images,
)


def run_case(case):
    case()
    return case.__name__


create_key()
with concurrent.futures.ThreadPoolExecutor(6) as executor:
    for case_name in executor.map(run_case, cases):
        print(f"start_list: {case_name}", flush=True)
