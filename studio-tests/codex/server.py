"""Use a short-lived Codex app-server for the discovery check."""

import json
import queue
import subprocess
import threading
import time


class CheckError(Exception):
    pass


class Server:
    def __init__(self, binary, root, env):
        self.process = subprocess.Popen([binary, 'app-server', '--listen', 'stdio://'], cwd=root, env=env,
                                        stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        self.messages = queue.Queue()
        self.reader = threading.Thread(target=self.read, daemon=True)
        self.reader.start()

    def read(self):
        try:
            while True:
                line = self.process.stdout.readline(2 * 1024 * 1024)
                if not line:
                    break
                if not line.endswith(b'\n'):
                    raise CheckError('Codex returned an oversized message.')
                self.messages.put(json.loads(line))
        except (OSError, ValueError, CheckError):
            self.messages.put({'read_error': True})
        finally:
            self.messages.put({'closed': True})

    def send(self, value):
        self.process.stdin.write((json.dumps(value) + '\n').encode())
        self.process.stdin.flush()

    def request(self, number, method, params):
        self.send({'id': number, 'method': method, 'params': params})
        deadline = time.monotonic() + 30
        while time.monotonic() < deadline:
            try:
                message = self.messages.get(timeout=max(0.01, deadline - time.monotonic()))
            except queue.Empty:
                break
            if not isinstance(message, dict) or message.get('read_error') or message.get('closed'):
                raise CheckError('Codex closed the connection or sent invalid data.')
            if 'id' in message and 'method' in message:
                raise CheckError('Codex requested interactive input.')
            if message.get('id') == number:
                if 'error' in message or not isinstance(message.get('result'), dict):
                    raise CheckError('Codex could not list the skills.')
                return message['result']
        raise CheckError('Codex did not answer in time.')

    def close(self):
        self.process.stdin.close()
        try:
            self.process.wait(timeout=5)
        except subprocess.TimeoutExpired:
            self.process.terminate()
            try:
                self.process.wait(timeout=3)
            except subprocess.TimeoutExpired:
                self.process.kill()
                self.process.wait()
        self.reader.join(timeout=3)
        if self.reader.is_alive():
            raise CheckError('Codex output remains open after the server stopped.')
        self.process.stdout.close()
