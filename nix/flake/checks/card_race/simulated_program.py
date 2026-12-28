import base64
import os
import pathlib
import select
import signal
import sys
import time

journal = pathlib.Path(os.environ["EVENT_JOURNAL"])
cards = pathlib.Path(os.environ["CARD_DIRECTORY"])
script = pathlib.Path(os.environ["CARD_MACHINE_SCRIPT"])
answers = pathlib.Path(os.environ["ANSWER_DIRECTORY"])
credential_pin = "123456"


def record_event(event):
    with journal.open("a") as target:
        target.write(f"{event}\n")


def take_line(path):
    first, _, remainder = path.read_text().partition("\n")
    path.write_text(remainder)
    return first


def list_tokens():
    record_event("listing")
    for card in sorted(cards.iterdir()):
        print(f"{card}: vendor=0x1050, product=0x0407 (Card {card.name})")


def make_credential():
    for _ in range(4):
        sys.stdin.readline()
    card = pathlib.Path(sys.argv[-1])
    print(f"Enter PIN for {card}: ", end="", file=sys.stderr, flush=True)
    pin = sys.stdin.readline().strip()
    if pin != credential_pin:
        record_event(f"refused {card.name}")
        sys.exit("fido2-cred: fido_dev_make_cred: FIDO_ERR_PIN_INVALID")
    record_event(f"credential {card.name}")


def answer_card_request():
    record_event("asked machine")
    condition, _, outcome = take_line(script).partition(":")
    while condition not in {"now", *journal.read_text().splitlines()}:
        readable, _, _ = select.select([sys.stdin], [], [], 0.02)
        if readable and not os.read(0, 256):
            record_event("cancelled machine")
            sys.exit(1)
    if outcome != "secret":
        record_event("failed machine")
        sys.exit(1)
    record_event("answered machine")
    secret = base64.b64encode(b"m" * 32).decode()
    print(f"cymenixos: secret {secret}")


def answer_session():
    request = sys.argv[-1]
    if "secret" in sys.argv:
        answer_card_request()
    elif request.startswith("cat "):
        print(os.environ["CARD_CHALLENGE"])
    elif request == "/bin/unlock":
        record_event(f"unlock {sys.stdin.readline().strip()}")
    else:
        sys.exit(1)


def close_window(*_):
    record_event("window closed")
    os._exit(0)


def show_dialog():
    description = ""
    label = ""
    print("OK", flush=True)
    for line in sys.stdin:
        command, _, text = line.strip().partition(" ")
        if command == "SETDESC":
            description = text.replace("%0A", "\n").strip()
        elif command == "SETPROMPT":
            label = text
        elif command == "MESSAGE":
            signal.signal(signal.SIGTERM, close_window)
            parts = [
                part
                for part in description.splitlines()
                if part.startswith(("Answered", "Touch"))
            ]
            record_event(" ".join(["window", *parts]))
            while True:
                time.sleep(60)
        elif command == "GETPIN":
            record_event(f"request {label} {description.splitlines()[0]}")
            print(f"D {take_line(answers / label)}", flush=True)
        print("OK", flush=True)


programs = {
    "fido2-token": list_tokens,
    "fido2-cred": make_credential,
    "ssh": answer_session,
    "pinentry": show_dialog,
}
programs[pathlib.Path(sys.argv[0]).name]()
