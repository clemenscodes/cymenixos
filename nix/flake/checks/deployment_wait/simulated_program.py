import base64
import json
import os
import pathlib
import sys

journal = pathlib.Path(os.environ["EVENT_JOURNAL"])
answers = pathlib.Path(os.environ["ANSWER_DIRECTORY"])
simulated_time = pathlib.Path(os.environ["SIMULATED_TIME"])


def record_event(event):
    seconds = simulated_time.read_text().strip()
    with journal.open("a") as target:
        target.write(f"{seconds} {event}\n")


def take_answer(name):
    path = answers / f"{name}.json"
    remainder = json.loads(path.read_text())
    if len(remainder) > 1:
        path.write_text(json.dumps(remainder[1:]))
    return remainder[0]


def refuse(complaint):
    print(complaint, file=sys.stderr)
    sys.exit(255)


def answer_probe(name):
    record_event(name)
    answer = take_answer(name)
    if answer["complaint"] is not None:
        refuse(answer["complaint"])
    print(answer["text"])


def scan_keys():
    answer_probe("scan")


def record_host_key():
    prefix = "UserKnownHostsFile="
    for word in sys.argv:
        if word.startswith(prefix):
            path = pathlib.Path(word.removeprefix(prefix))
            path.write_text("oro ssh-ed25519 image\n")


def print_configuration():
    print("hostname 127.0.0.1\nport 22\naddressfamily any")


def answer_card_request():
    record_event("card")
    secret = base64.b64encode(b"m" * 32).decode()
    print(f"cymenixos: secret {secret}")


def answer_session():
    request = sys.argv[-1]
    kinds = [
        kind
        for kind in ("source", "image", "endpoint")
        if any(f"/{kind}-%C" in word for word in sys.argv)
    ]
    if "-G" in sys.argv:
        print_configuration()
    elif "secret" in sys.argv:
        answer_card_request()
    elif request == "true" and kinds == ["image"]:
        answer_probe("image")
    elif request == "true":
        answer_probe("admission")
    elif request == "cat /run/cymenixos/current_generation":
        record_host_key()
        answer_probe("generation" if kinds == ["image"] else "presence")
    elif request == "cat /run/cymenixos/unlocking.challenge":
        if "HostKeyAlias=oro" in sys.argv and "HostName=127.0.0.1" in sys.argv:
            record_event("answering address")
        answer_probe("endpoint")
    elif request == "/bin/unlock":
        line = sys.stdin.readline()
        record_event(f"unlock {line.partition(':')[0].strip()}")
    elif request == "-t":
        record_event("shell")
    else:
        sys.stdin.buffer.read()
        for word in ("reboot", "poweroff", "cymenixos install"):
            if word in request:
                record_event(word)


def create_host_key():
    path = pathlib.Path(sys.argv[sys.argv.index("-f") + 1])
    path.write_text("private key\n")
    path.with_name(f"{path.name}.pub").write_text("ssh-ed25519 public\n")


def list_requisites():
    if "--requisites" in sys.argv:
        print("\n".join(sys.argv[3:]))


def show_dialog():
    description = ""
    print("OK", flush=True)
    for line in sys.stdin:
        command, _, text = line.strip().partition(" ")
        if command == "SETDESC":
            description = text.split("%0A")[-1]
        elif command == "GETPIN":
            record_event(f"passphrase {description}")
            print(f"D {take_answer('passphrase')}", flush=True)
        print("OK", flush=True)


programs = {
    "fido2-token": lambda: None,
    "nix-store": list_requisites,
    "pinentry": show_dialog,
    "ssh": answer_session,
    "ssh-keygen": create_host_key,
    "ssh-keyscan": scan_keys,
}
programs[pathlib.Path(sys.argv[0]).name]()
