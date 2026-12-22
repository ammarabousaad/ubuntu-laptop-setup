#!/usr/bin/env python3
"""Add keyboard light modes for boards we tested that asusctl does not list yet."""
import sys

TESTED = {"FA608UM": "FA608WI"}  # new board: sibling whose entry is copied

path, board = sys.argv[1:3]
text = open(path, encoding="utf-8").read()
sibling = TESTED.get(board)
if not sibling or f'device_name: "{board}"' in text:
    sys.exit(0)
at = text.index(f'device_name: "{sibling}"')
start = text.rindex("    (\n", 0, at)
end = text.index("    ),\n", at) + len("    ),\n")
entry = text[start:end].replace(sibling, board)
open(path, "w", encoding="utf-8").write(text[:start] + entry + text[start:])
print(f"   Added keyboard light modes for {board}")
