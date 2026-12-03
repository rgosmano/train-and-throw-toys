"""Minimal stdio MCP client for Roblox StudioMCP.exe: lets local scripts call Studio tools
(execute_luau etc.) without pasting file contents through the chat.
Usage: python mcpcall.py <tool> '<json args>'   (or import call())"""
import json, subprocess, sys, os, threading, queue

EXE = os.path.expandvars(r"%LOCALAPPDATA%\Roblox\mcp.bat")

class Client:
    def __init__(self):
        self.p = subprocess.Popen(["cmd", "/c", EXE], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                  stderr=subprocess.DEVNULL, bufsize=0)
        self.q, self.id = queue.Queue(), 0
        threading.Thread(target=self._read, daemon=True).start()
        self.req("initialize", {"protocolVersion": "2025-06-18", "capabilities": {},
                                "clientInfo": {"name": "sync", "version": "1"}})
        self._send({"jsonrpc": "2.0", "method": "notifications/initialized"})

    def _read(self):
        for line in self.p.stdout:
            line = line.strip()
            if line:
                try: self.q.put(json.loads(line))
                except Exception: pass

    def _send(self, obj):
        self.p.stdin.write((json.dumps(obj) + "\n").encode()); self.p.stdin.flush()

    def req(self, method, params, timeout=180):
        self.id += 1; rid = self.id
        self._send({"jsonrpc": "2.0", "id": rid, "method": method, "params": params})
        while True:
            m = self.q.get(timeout=timeout)
            if m.get("id") == rid:
                return m

    def call(self, tool, args, timeout=180):
        r = self.req("tools/call", {"name": tool, "arguments": args}, timeout)
        if "error" in r: return "ERROR: " + json.dumps(r["error"])
        return "\n".join(c.get("text", "") for c in r["result"].get("content", []))

    def close(self):
        try: self.p.kill()
        except Exception: pass

if __name__ == "__main__":
    c = Client()
    try: print(c.call(sys.argv[1], json.loads(sys.argv[2]) if len(sys.argv) > 2 else {}))
    finally: c.close()
