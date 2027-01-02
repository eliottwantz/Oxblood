#!/usr/bin/env python3
"""Records a signature that packslip made with --no-log in the public log, and puts the log's receipt in its bundle.

packslip can't do that in Sealwax's sealed room: it asks a service of macOS whether the log's certificate is good, and the
room has none. It takes no private key, only the signed bundle, so it's done out here. The app and packslip check the
receipt like any other.

usage: log.py BUNDLE PUBLIC-KEY
"""
import base64
import json
import sys
import urllib.error
import urllib.request

LOG = "https://rekor.sigstore.dev/api/v1/log/entries"


def b64(data):
    return base64.b64encode(data).decode()


def unhex(text):
    return b64(bytes.fromhex(text))


def proposal(bundle, pub):
    """What the log is asked to record. `pub` is the text of a minisign .pub file."""
    raw = base64.b64decode(pub.splitlines()[1])
    if len(raw) != 42 or raw[:2] != b"Ed":
        raise SystemExit("log.py: that isn't an Ed25519 public key")
    # The key as the log wants it: in PEM, after the bytes that say it's Ed25519.
    pem = f"-----BEGIN PUBLIC KEY-----\n{b64(bytes.fromhex('302a300506032b6570032100') + raw[10:])}\n-----END PUBLIC KEY-----\n"
    content = {"envelope": json.dumps(bundle["dsseEnvelope"]), "verifiers": [b64(pem.encode())]}
    return {"apiVersion": "0.0.1", "kind": "dsse", "spec": {"proposedContent": content}}


def receipt(entry):
    """What the log answered, the way a bundle has it."""
    body = json.loads(base64.b64decode(entry["body"]))
    proof = entry["verification"]["inclusionProof"]
    return {
        "logIndex": str(entry["logIndex"]),
        "logId": {"keyId": unhex(entry["logID"])},
        "kindVersion": {"kind": body["kind"], "version": body["apiVersion"]},
        "integratedTime": str(entry["integratedTime"]),
        "inclusionPromise": {"signedEntryTimestamp": entry["verification"]["signedEntryTimestamp"]},
        "inclusionProof": {
            "logIndex": str(proof["logIndex"]),
            "rootHash": unhex(proof["rootHash"]),
            "treeSize": str(proof["treeSize"]),
            "hashes": [unhex(h) for h in proof["hashes"]],
            "checkpoint": {"envelope": proof["checkpoint"]},
        },
        "canonicalizedBody": entry["body"],
    }


def main():
    path, pub = sys.argv[1:]
    with open(path) as file:
        bundle = json.load(file)
    with open(pub) as file:
        ask = json.dumps(proposal(bundle, file.read())).encode()
    headers = {"Content-Type": "application/json", "Accept": "application/json"}
    try:
        with urllib.request.urlopen(urllib.request.Request(LOG, ask, headers), timeout=60) as answer:
            (entry,) = json.load(answer).values()
    except urllib.error.HTTPError as e:
        raise SystemExit(f"log.py: the public log refused the signature ({e.code}): {e.read().decode(errors='replace')[:500]}")
    except OSError as e:
        raise SystemExit(f"log.py: can't reach the public log: {e}")
    bundle["verificationMaterial"]["tlogEntries"] = [receipt(entry)]
    with open(path, "w") as file:
        json.dump(bundle, file)


if __name__ == "__main__":
    main()
