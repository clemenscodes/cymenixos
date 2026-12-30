import json
import os
import pathlib
import signal
import subprocess
import sys
import tempfile
import time

progress_seconds = 60
stop_seconds = 2


class Server:
    def __init__(self, name, port, **variables):
        self.name = name
        self.root = pathlib.Path(tempfile.mkdtemp())
        settings = {"Detectors": {"detectors": {"ASUS Aura Motherboard": True}}}
        (self.root / "OpenRGB.json").write_text(json.dumps(settings))
        self.report = self.root / "report"
        environment = {
            **os.environ,
            **variables,
            "HOME": str(self.root),
            "LD_PRELOAD": os.environ["SIMULATED_DEVICE"],
            "QT_QPA_PLATFORM": "offscreen",
        }
        words = [os.environ["OPENRGB"], "--server", "--server-host", "127.0.0.1"]
        words += ["--server-port", str(port), "--config", str(self.root)]
        with self.report.open("w") as report:
            self.process = subprocess.Popen(
                words, env=environment, stdout=report, stderr=report
            )

    def fail(self, description):
        self.process.kill()
        print(self.report.read_text())
        sys.exit(f"error: silent_device: {self.name}: {description}")

    def wait(self, text):
        start = time.monotonic()
        while text not in self.report.read_text():
            if self.process.poll() is not None:
                self.fail(f"ended before {text!r}")
            if time.monotonic() - start > progress_seconds:
                self.fail(f"missing: {text!r}")
            time.sleep(0.05)

    def stop(self):
        start = time.monotonic()
        self.process.send_signal(signal.SIGTERM)
        try:
            status = self.process.wait(progress_seconds)
        except subprocess.TimeoutExpired:
            self.fail("no end after SIGTERM")
        duration = time.monotonic() - start
        if duration > stop_seconds or status != 0:
            self.fail(f"status {status} {duration:.1f} s after SIGTERM")
        if "open lamp_array" in self.report.read_text():
            self.fail("the lamp array was opened")
        print(f"silent_device: {self.name}: ended {duration:.2f} s after SIGTERM")


silent = Server("silent_device", 16742)
stuck = Server("stuck_device", 16743, STUCK_DEVICE="yes")
silent.wait("no reply from aura within")
silent.stop()
stuck.wait("open aura")
stuck.stop()
