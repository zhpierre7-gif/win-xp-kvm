#!/usr/bin/env python3
"""Cliente QMP mínimo: qmp.py SOCK sendkeys SEG_INICIO SEG_FIM [tecla] | screendump ARQ | key TECLA... | type TEXTO | cmd NOME"""
import json, socket, sys, time

def connect(path, tries=100):
    s = socket.socket(socket.AF_UNIX)
    for _ in range(tries):
        try:
            s.connect(path); break
        except OSError:
            time.sleep(0.2)
    else:
        sys.exit("qmp: socket indisponivel")
    f = s.makefile("rw")
    f.readline()
    def call(cmd, **args):
        f.write(json.dumps({"execute": cmd, "arguments": args}) + "\n"); f.flush()
        while True:
            r = json.loads(f.readline())
            if "return" in r or "error" in r: return r
    call("qmp_capabilities")
    return call

def main():
    sock, action, *a = sys.argv[1:]
    call = connect(sock)
    if action == "sendkeys":  # pressiona uma tecla a cada 0.5s entre inicio e fim (passa o "Press any key to boot from CD")
        start, end = float(a[0]), float(a[1]); key = a[2] if len(a) > 2 else "spc"
        t0 = time.time(); time.sleep(start)
        while time.time() - t0 < end:
            if "error" in call("send-key", keys=[{"type": "qcode", "data": key}]): break
            time.sleep(0.5)
    elif action == "key":  # key QCODE [QCODE...]: envia um atalho (ex.: key ret, key alt f4)
        print(call("send-key", keys=[{"type": "qcode", "data": k} for k in a]))
    elif action == "type":  # type TEXTO: digita letras, digitos e espaco (maiusculas via shift)
        for ch in " ".join(a):
            q = "spc" if ch == " " else ch.lower()
            keys = ([{"type": "qcode", "data": "shift"}] if ch.isupper() else []) + [{"type": "qcode", "data": q}]
            call("send-key", keys=keys); time.sleep(0.1)
    elif action == "screendump":
        print(call("screendump", filename=a[0]))
    elif action == "cmd":
        print(call(a[0]))

main()
