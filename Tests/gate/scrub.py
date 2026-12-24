#!/usr/bin/env python3
"""The filter for everything a job on the owner's Mac prints or keeps, because this repository's logs are public.

  something | python3 -u Tests/gate/scrub.py          or          python3 Tests/gate/scrub.py FILE

It replaces the workspace path, the home folder, the account's name and the machine's names in each line. It prints
nothing about itself: a closed pipe or an error ends it without a word, since a traceback would print a path.
"""
import os, sys; sys.path[:] = [p for p in sys.path if __name__ != "__main__" or os.path.realpath(p) not in (os.path.dirname(os.path.realpath(__file__)), os.getcwd())]   # Python's own modules alone
import subprocess


def names():
    found = [(os.environ.get("GITHUB_WORKSPACE", ""), "WS"), (os.environ.get("HOME", "").rstrip("/"), "HOME")]
    found.append((os.path.basename(found[1][0]), "ACCOUNT"))
    for key in ("ComputerName", "LocalHostName", "HostName"):
        try:
            found.append((subprocess.run(["scutil", "--get", key], capture_output=True, text=True).stdout.strip(), "MACHINE"))
        except OSError:
            pass
    node = os.uname().nodename
    found += [(node, "MACHINE"), (node.split(".")[0], "MACHINE")]
    return sorted({f for f in found if len(f[0]) > 2 and f[0] not in ("am-mac", "am-mac-2", "am-mac-3")}, key=lambda f: -len(f[0]))


def main():
    try:
        swaps = names()
        with (open(sys.argv[1], errors="replace") if len(sys.argv) > 1 else sys.stdin) as lines:
            for line in lines:
                for name, word in swaps:
                    line = line.replace(name, word)
                sys.stdout.write(line)
                sys.stdout.flush()
    except BaseException:
        os._exit(0)


if __name__ == "__main__":
    main()
