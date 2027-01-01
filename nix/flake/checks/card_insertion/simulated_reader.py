import os
import pathlib
import subprocess
import sys

root = pathlib.Path(os.environ["INSERTION_DIRECTORY"])
serial = "D2760001240100000006316312440000"
grip = (root / "grip").read_text()


def send(line):
    sys.stdout.write(line + "\n")
    sys.stdout.flush()


def plugged():
    return (root / "card").exists()


def sign(digest):
    answer = root / "answer"
    requests = [
        f"SIGKEY {grip}",
        f"SETHASH {digest}",
        f"/datafile {answer}",
        "PKSIGN",
        "/bye",
    ]
    environment = {**os.environ, "GNUPGHOME": str(root / "source")}
    subprocess.run(
        ["gpg-connect-agent", *requests],
        env=environment,
        stdout=subprocess.DEVNULL,
        check=True,
    )
    signature = answer.read_bytes()
    parts = []
    for mark in (b"(1:r32:", b"(1:s32:"):
        start = signature.index(mark) + len(mark)
        parts.append(signature[start : start + 32])
    return b"".join(parts)


def escaped(data):
    return "".join(f"%{byte:02X}" for byte in data)


send("OK simulated reader")
digest = ""
for line in sys.stdin:
    request, _, rest = line.rstrip("\n").partition(" ")
    if request == "BYE":
        send("OK")
        break
    if request in ("SERIALNO", "KEYINFO", "GETATTR", "PKSIGN") and not plugged():
        send("ERR 100696144 No such device <SCD>")
    elif request == "SERIALNO":
        demanded = rest.partition("--demand=")[2]
        if demanded and demanded != serial:
            send("ERR 100696144 No such device <SCD>")
        else:
            send(f"S SERIALNO {serial}")
            send("OK")
    elif request == "KEYINFO":
        send(f"S KEYINFO {grip} T {serial} OPENPGP.1 sc")
        send("OK")
    elif request == "SETDATA":
        digest = rest.removeprefix("--append ")
        send("OK")
    elif request == "PKSIGN":
        send("INQUIRE NEEDPIN ||Please unlock the card%0A%0ANumber: 31 631 244")
        pin = sys.stdin.readline().rstrip("\n")
        if pin.startswith("D "):
            pin = pin[2:].partition("%00")[0]
            sys.stdin.readline()
        with (root / "journal").open("a") as journal:
            journal.write(f"reader {os.getpid()} {pin}\n")
        if pin.rstrip("\0") != "123456":
            send("ERR 100663383 Bad PIN <SCD>")
            continue
        algorithm, digits = (10, 128) if "--hash=sha512" in rest else (8, 64)
        send("D " + escaped(sign(f"{algorithm} {digest[-digits:]}")))
        send("OK")
    elif request == "GETINFO" and rest == "socket_name":
        send("ERR 100663315 No data <SCD>")
    else:
        send("OK")
