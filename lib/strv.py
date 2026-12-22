#!/usr/bin/env python3
"""Add or remove entries in a GSettings list: strv.py SCHEMA[:PATH] KEY add|remove VALUE..."""
import ast
import subprocess
import sys

schema, key, action, *values = sys.argv[1:]
raw = subprocess.check_output(["gsettings", "get", schema, key], text=True)
now = ast.literal_eval(raw.strip().replace("@as ", ""))
if action == "add":
    new = now + [v for v in values if v not in now]
else:
    new = [v for v in now if v not in values]
if new != now:
    subprocess.check_call(["gsettings", "set", schema, key, str(new)])
