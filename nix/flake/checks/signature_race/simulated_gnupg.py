import os
import pathlib
import signal
import sys
import time

root = pathlib.Path(os.environ["RACE_DIRECTORY"])
program = pathlib.Path(sys.argv[0]).name
arguments = sys.argv[1:]
machine = pathlib.Path(os.environ.get("GNUPGHOME", "local")).name
key = "SIGNINGKEY"
grip = "A" * 40


def record(*words):
    with (root / "journal").open("a") as journal:
        journal.write(" ".join(words) + "\n")


def cards():
    path = root / "cards" / machine
    return path.read_text().split() if path.exists() else None


def take(directory):
    path = root / directory / machine
    while True:
        lines = path.read_text().splitlines() if path.exists() else []
        if lines:
            draft = path.with_name(f".{machine}")
            draft.write_text("".join(f"{line}\n" for line in lines[1:]))
            draft.rename(path)
            return lines[0]
        time.sleep(0.02)


def close_window(received_signal, frame):
    record("closed", machine)
    sys.exit(1)


def answer_agent():
    if cards() is None:
        print("gpg-connect-agent: can't connect to the agent")
        sys.exit(2)
    for request in arguments:
        if request == "GETINFO version":
            print("D 2.4.9\nOK")
        elif request.startswith("SCD SERIALNO --demand="):
            serial = request.partition("=")[2]
            if serial in cards():
                first = root / "first" / machine
                first.write_text(serial)
                print(f"S SERIALNO {serial}\nOK")
            else:
                print("ERR 100696144 No such device <SCD>")
        elif request.startswith("GET_PASSPHRASE "):
            signal.signal(signal.SIGTERM, close_window)
            record("window", machine, request.split()[-1])
            answer = take("answers")
            record("answer", machine)
            print(f"D {answer}\nOK" if not answer.startswith("ERR") else answer)
        elif request.startswith("OPTION "):
            print("OK")


def sign():
    options = " ".join(arguments)
    if "--export" in arguments:
        print("KEY")
        return
    if "--import" in arguments:
        return
    if "--list-secret-keys" in arguments:
        print(f"sec:u:255:22:{key}:0:::u:::cESCA:::#:::23::0:")
        print("ssb:u:255:22:SUBKEY:0::::::s:::serial::ed25519::")
        print(f"grp:::::::::{grip}:")
        return
    payload = sys.stdin.read()
    pin = os.read(3, 64).decode().rstrip("\n")
    present = cards() or []
    first = root / "first" / machine
    if first.exists() and first.read_text() in present:
        present = [first.read_text()]
    record("signer", machine, "pin", pin)
    outcome = take("touches")
    if payload != "payload\n" or "loopback" not in options:
        outcome = "malformed"
    if outcome == "touch" and pin == f"pin-{present[0]}":
        print(f"SIGNATURE-{present[0]}")
        print("[GNUPG:] SIG_CREATED", file=sys.stderr)
        return
    code = {"missed": 100663358, "touch": 100663383}.get(outcome, 100663404)
    record("failure", machine, outcome)
    print(f"[GNUPG:] FAILURE sign {code}", file=sys.stderr)
    sys.exit(2)


if program == "gpgconf":
    print(root / "home")
elif program == "gpg-connect-agent":
    answer_agent()
else:
    sign()
