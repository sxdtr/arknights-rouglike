"""Run with Python 3.11+ and the pinned websockets dependency. Loopback only."""
import argparse
import json
import subprocess
import sys
from contextlib import ExitStack
from pathlib import Path
from websockets.sync.client import connect
from websockets.exceptions import ConnectionClosed

def packet(op, **args):
    return json.dumps({"v":109,"op":op,**args})

def read(ws, op):
    result = json.loads(ws.recv(timeout=3))
    assert result["op"] == op, result
    return result

def exercise(url):
    with ExitStack() as stack:
        def start(op, **fields):
            peer=stack.enter_context(connect(url, open_timeout=4, close_timeout=1, proxy=None))
            peer.send(packet(op, **fields))
            return peer
        def reject(op, reason, **fields):
            peer = start(op, **fields)
            assert read(peer,"error")["reason"]==reason
        host=start("host")
        key=read(host,"welcome")["code"]
        assert len(key)==6 and key.isdigit()
        reject("join","missing",code="888888" if key!="888888" else "999999")
        reject("join","code",code="abc")
        reject("join","version",code=key,v=108)
        party=[]
        for i in (2,3,4):
            guest=start("join",code=key)
            assert read(guest,"welcome")["seat"]==i
            assert read(host,"enter")["seat"]==i
            party.append(guest)
        reject("join","full",code=key)
        host.send(b"\x00Sabc")
        for peer in party: assert peer.recv(timeout=3)==b"\x01Sabc"
        party[1].send(b"\x01Jready")
        assert host.recv(timeout=3)==b"\x03Jready"
        party[0].send(b"\x00Sxxx")
        assert read(party[0],"error")["reason"]=="bad"
        assert read(host,"left")["seat"]==2
        replacement=start("join",code=key)
        assert read(replacement,"welcome")["seat"]==2
        assert read(host,"enter")["seat"]==2
        host.send(packet("lock"))
        host.send(b"\x02Jfinal")
        assert replacement.recv(timeout=3)==b"\x01Jfinal"
        reject("join","playing",code=key)
        host.close()
        for peer in [replacement,*party[1:]]:
            try: peer.recv(timeout=3)
            except ConnectionClosed: pass
            else: raise AssertionError("server did not end room")
        reject("join","missing",code=key)
        print("PASS service: version, code, capacity, source binding, seat reuse, late join, teardown")

if __name__=="__main__":
    cli=argparse.ArgumentParser()
    cli.add_argument("--bundle",type=Path)
    args=cli.parse_args()
    service=([str(args.bundle/"runtime"/"python.exe"),"-u",str(args.bundle/"joint-relay.pyz")] if args.bundle else
             [sys.executable,"-u",str(Path(__file__).resolve().parents[1]/"tools/joint/relay.py")])
    with subprocess.Popen(service+["--bind","127.0.0.1","--port","0"],stdout=subprocess.PIPE,stderr=subprocess.STDOUT) as server:
        try:
            line=server.stdout.readline().decode(errors="replace")
            assert "ws://127.0.0.1:" in line, line
            exercise(line.split(" | ")[1])
        finally:
            server.terminate()
