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
race_mark = "cymenixos-card-race"
matcha = "D2760001240100000006318619240000"
sequwitie = "D2760001240100000006316312440000"
insertion_text = "Please+insert+the+card+with+serial+number:%0A%0A"


def record(*words):
    with (root / "journal").open("a") as journal:
        journal.write(" ".join(words) + "\n")


def cards():
    path = root / "cards" / machine
    return path.read_text().split() if path.exists() else None


def plugged_keys():
    plugged = cards()
    if plugged is None:
        fail(67109141)
    return [serial for serial in plugged if serial in (matcha, sequwitie)]


def fail(code):
    record("failure", machine, str(code))
    print(f"[GNUPG:] FAILURE sign {code}", file=sys.stderr)
    sys.exit(2)


def take(directory):
    path = root / directory / machine
    while True:
        if cards() is None:
            fail(67109141)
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


def socket_link():
    return root / "runtime/gnupg" / f"d.{machine}" / "S.gpg-agent"


def is_reachable():
    forwarded_socket = root / "runtime/gnupg-remote" / machine / "S.gpg-agent"
    return machine == "local" or (
        socket_link().exists() and socket_link().samefile(forwarded_socket)
    )


def answer_agent():
    if cards() is None or not is_reachable():
        print("gpg-connect-agent: can't connect to the agent")
        sys.exit(2)
    for request in arguments:
        if request == "GETINFO version":
            print("D 2.4.9\nOK")
        elif request.startswith("SCD SERIALNO --demand="):
            serial = request.partition("=")[2]
            while "busy" in cards():
                time.sleep(0.02)
            if serial in cards():
                print(f"S SERIALNO {serial}\nOK")
            else:
                print("ERR 100696144 No such device <SCD>")
        elif request.startswith("GET_CONFIRMATION "):
            confirm(request.removeprefix("GET_CONFIRMATION "))
        elif request.startswith("OPTION "):
            if request != f"OPTION putenv=PINENTRY_USER_DATA={race_mark}":
                sys.exit("malformed")
            print("OK")


def confirm(text):
    if not text.startswith(insertion_text):
        sys.exit("malformed")
    signal.signal(signal.SIGTERM, close_window)
    names = text.removeprefix(insertion_text).replace("+", "").split("%0A")
    record("insertion", machine, *filter(None, names))
    if take("buttons") == "Cancel":
        print("ERR 83886179 Operation cancelled <Pinentry>")
    else:
        print("OK")


def sign():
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
    if not is_reachable():
        print("gpg: no agent", file=sys.stderr)
        sys.exit(2)
    payload = sys.stdin.read()
    if payload != "payload\n" or os.environ["PINENTRY_USER_DATA"] != race_mark:
        sys.exit("malformed")
    signal.signal(signal.SIGTERM, close_window)
    if not plugged_keys():
        record("insertion", machine, "of gpg")
        fail(83886179)
    serial = plugged_keys()[0]
    record("window", machine, serial)
    pin = take("answers")
    if pin == "Cancel":
        fail(83886179)
    if pin == "Timeout":
        fail(83886142)
    record("signer", machine, "pin", pin)
    if serial not in plugged_keys():
        fail(100663408)
    if pin != f"pin-{serial}":
        fail(100663383)
    if take("touches") == "missed":
        fail(100663358)
    print(f"SIGNATURE-{serial}")
    print("[GNUPG:] SIG_CREATED", file=sys.stderr)


def answer_directories():
    if "--create-socketdir" in arguments:
        socket_link().parent.mkdir(parents=True, exist_ok=True)
    elif "agent-socket" in arguments:
        print(socket_link())
    else:
        print(root / "home")


if program == "gpgconf":
    answer_directories()
elif program == "gpg-connect-agent":
    answer_agent()
else:
    sign()
