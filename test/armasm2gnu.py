"""Translates the armasm sources of this repository into GNU as syntax.

Only the constructs used here are supported: this is not a general converter.
The entry point of the translated code is always called `routine`.
"""
import re

HEADER = [".syntax unified", ".arch armv7-a", ".fpu neon-vfpv3", ".arm"]
FOOTER = ['.section .note.GNU-stack,"",%progbits']
ENTRY_LABEL = [".global routine", ".type routine, %function", "routine:"]
# Bare-metal setup of the benchmarks (coprocessor access, FPU enable), not allowed in user mode.
PRIVILEGED_PREFIXES = ("mcrp15", "vmsrfpexc", "movr10,#0x00500000", "movr10,#0x40000000")
IGNORED_DIRECTIVES = ("ENTRY", "ENDP", "END", "EXPORT")


def convert_instruction(text):
    converted = ""

    if re.match(r"dcd\s", text, re.I):
        converted = ".word " + text.split(None, 1)[1]
    elif re.match(r"space\s", text, re.I):
        converted = ".space " + text.split(None, 1)[1]
    else:
        converted = re.sub(r"vmov\.f64(\s+[qd]\d+\s*,\s*)#0\s*$", r"vmov.i32\1#0", text, flags=re.I)
        converted = re.sub(r"vmov\.f64(\s+d\d+\s*,\s*)#1\s*$", r"vmov.f64\1#1.0", converted, flags=re.I)
    return converted


def convert_standalone_instruction(text):
    """The benchmarks are bare-metal programs: turn them into callable functions."""
    converted = ""

    compact = re.sub(r"\s+", "", text.lower())

    if compact == "movpc,#0":
        converted = "bx lr\n.ltorg"
    elif not compact.startswith(PRIVILEGED_PREFIXES):
        converted = convert_instruction(text)
    return converted


def convert_area(text, standalone):
    converted = [".text"]

    section = text.split(None, 1)[1].split(",")[0].strip().upper()

    if section == "DATA":
        converted = [".data", ".global B", ".global SV"]
    elif standalone:
        converted.extend(ENTRY_LABEL)
    return converted


def convert_line(line, standalone):
    converted = []
    label = []
    instruction = ""

    text = line.strip()
    words = text.split()

    def convert(source):
        if standalone:
            result = convert_standalone_instruction(source)
        else:
            result = convert_instruction(source)
        return result

    if len(words) >= 3 and words[1].lower() == "equ":
        converted = [f".equ {words[0]}, {words[2]}"]
    elif len(words) >= 3 and words[1].lower() == "rn":
        converted = [f"{words[0]} .req r{words[2]}"]
    elif words[0].upper() == "AREA":
        converted = convert_area(text, standalone)
    elif words[0].upper() in IGNORED_DIRECTIVES:
        converted = []
    elif len(words) == 2 and words[1].upper() == "PROC":
        converted = list(ENTRY_LABEL)
    elif not line[0].isspace():
        label = [words[0] + ":"]
        instruction = text[len(words[0]):].strip()
        converted = label
        if instruction:
            converted.append(convert(instruction))
    else:
        converted = [convert(text)]
    return converted


def translate(source, standalone):
    """`standalone` is True for the benchmarks, whose code is a program rather than a function."""
    line = ""

    output = list(HEADER)

    for raw in source.splitlines():
        line = raw.split(";")[0].rstrip()
        if line.strip():
            output.extend(convert_line(line, standalone))
    output.extend(FOOTER)
    return "\n".join(output) + "\n"
