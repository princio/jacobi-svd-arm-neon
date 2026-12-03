"""Runs the routines under QEMU and compares the singular values with a reference.

Meant to be executed inside the test image: see run.sh.
"""
import math
import random
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from armasm2gnu import translate

TEST = Path(__file__).resolve().parent
REPO = TEST.parent
COMPILER = ["arm-linux-gnueabihf-gcc", "-std=gnu99", "-O1", "-static", "-march=armv7-a", "-mfpu=neon-vfpv3"]
# Largest accepted relative error on a singular value
LIMIT_64 = 1e-5
LIMIT_32 = 2e-3
# All the possible remainders of M divided by 4
RANDOM_SIZES = ((8, 6), (9, 6), (10, 6), (11, 6), (21, 15))
BENCHMARK_SIZES = ("20x15", "40x30", "100x75", "200x150")


def build(case, harness, assembly, standalone, defines):
    command = []

    shutil.copy(TEST / "harness.h", case)
    shutil.copy(TEST / "abi_call.s", case)
    shutil.copy(TEST / harness, case / "harness.c")
    (case / "routine.s").write_text(translate(assembly, standalone))
    command = COMPILER + defines + ["harness.c", "routine.s", "abi_call.s", "-o", "program", "-lm"]
    subprocess.run(command, cwd=case, check=True)


def execute(case, arguments):
    command = ["timeout", "300", "qemu-arm", str(case / "program")] + arguments
    return subprocess.run(command, capture_output=True, text=True)


def report(label, passed, detail):
    status = "FAIL"

    if passed:
        status = "ok"
    print(f"  {status:4s}  {label:28s} {detail}", flush=True)
    return passed


def check(case, label, limit, arguments):
    fields = []
    clobbered = []
    sweeps_left = 0
    error = math.nan
    detail = ""
    passed = False

    done = execute(case, arguments)

    if done.returncode != 0:
        detail = f"crash or timeout (exit {done.returncode})"
    else:
        fields = done.stdout.split()
        sweeps_left = int(fields[0])
        error = float(fields[1])
        clobbered = fields[2:]
        detail = f"error {error:.1e}"
        passed = error < limit and sweeps_left > 0 and not clobbered
        if sweeps_left <= 0:
            detail += ", did not converge"
        if clobbered:
            detail += ", does not preserve " + " ".join(clobbered)
    return report(label, passed, detail)


def resize(source, rows, columns):
    resized = re.sub(r"(?m)^M(\s+equ\s+)\d+", rf"M\g<1>{rows}", source)
    return re.sub(r"(?m)^N(\s+equ\s+)\d+", rf"N\g<1>{columns}", resized)


def check_matrix(work, name, header, rows, columns):
    """Checks both routines and the C implementation on the matrix of `header`."""
    case = None
    results = []

    routines = (("jacobi64", LIMIT_64), ("jacobi32", LIMIT_32))

    for routine, limit in routines:
        case = work / f"{routine}_{name}"
        case.mkdir()
        shutil.copy(REPO / "src/main.c", case)
        (case / "jacobi.h").write_text(header)
        assembly = resize((REPO / f"src/{routine}.s").read_text(), rows, columns)
        build(case, "harness_routine.c", assembly, False, ["-DjacobiSVD64=routine"])
        results.append(check(case, f"{routine}.s {rows}x{columns}", limit, []))
    results.append(check(case, f"main.c (C) {rows}x{columns}", LIMIT_64, ["c"]))
    return results


def reference_singular_values(matrix):
    """Jacobi eigenvalue iterations on the transpose of A times A, in double precision."""
    tau = 0.0
    t = 0.0
    c = 0.0
    s = 0.0
    a = 0.0
    b = 0.0

    rows = len(matrix)
    columns = len(matrix[0])
    g = [[sum(matrix[r][i] * matrix[r][j] for r in range(rows)) for j in range(columns)] for i in range(columns)]

    for _ in range(60):
        for p in range(columns - 1):
            for q in range(p + 1, columns):
                if abs(g[p][q]) > 1e-14:
                    tau = (g[q][q] - g[p][p]) / (2 * g[p][q])
                    t = math.copysign(1, tau) / (abs(tau) + math.sqrt(1 + tau * tau))
                    c = 1 / math.sqrt(1 + t * t)
                    s = c * t
                    for k in range(columns):
                        a, b = g[k][p], g[k][q]
                        g[k][p], g[k][q] = c * a - s * b, s * a + c * b
                    for k in range(columns):
                        a, b = g[p][k], g[q][k]
                        g[p][k], g[q][k] = c * a - s * b, s * a + c * b
    return [math.sqrt(g[i][i]) for i in range(columns)]


def random_header(rows, columns):
    """Same content as the jacobi.h written by octave/editFilesForC.m."""
    generator = random.Random(rows * 1000 + columns)
    matrix = [[float(f"{generator.gauss(0, 1):.7f}") for _ in range(columns)] for _ in range(rows)]
    by_rows = ", ".join("{" + ", ".join(map(str, row)) + "}" for row in matrix)
    by_columns = ", ".join(str(matrix[r][c]) for c in range(columns) for r in range(rows))
    reference = ", ".join(f"{value:.9f}" for value in reference_singular_values(matrix))

    return "\n".join([
        f"#define M {rows}",
        f"#define N {columns}",
        "float eps = 0.000001;",
        f"float mtxA[M][N] = {{{by_rows}}};",
        f"float mtxB[N*M] = {{{by_columns}}};",
        f"float single_values[N] = {{{reference}}};",
        "float SV[N];",
        "extern int jacobiSVD64(float * matrix_ptr, float * sv_ptr, float * eps);",
        "",
    ])


def check_benchmark(work, size):
    """The expected values are listed in the last comment line of each benchmark."""
    passed = False
    error = math.nan
    detail = ""

    source = (REPO / f"benchmarks/Trace32-{size}/jacobi64.s").read_text()
    listing = [line for line in source.splitlines() if line.startswith(";|")][-1]
    values = [float(value) for value in listing.strip(";").split("|") if value.strip()]
    expected = ", ".join(map(str, values))
    case = work / f"benchmark_{size}"

    case.mkdir()
    (case / "expected.h").write_text(f"#define N {len(values)}\nfloat expected[N] = {{{expected}}};\n")
    build(case, "harness_benchmark.c", source, True, [])
    done = execute(case, [])
    if done.returncode != 0:
        detail = f"crash or timeout (exit {done.returncode})"
    else:
        error = float(done.stdout)
        detail = f"error {error:.1e}"
        passed = error < LIMIT_64
    return report(f"Trace32-{size}", passed, detail)


def run_all(work):
    results = []

    header = (REPO / "src/jacobi.h").read_text()
    rows = int(re.search(r"#define M (\d+)", header).group(1))
    columns = int(re.search(r"#define N (\d+)", header).group(1))

    print("Matrix of src/jacobi.h")
    results.extend(check_matrix(work, "repository", header, rows, columns))
    print("Random matrices")
    for random_rows, random_columns in RANDOM_SIZES:
        generated = random_header(random_rows, random_columns)
        name = f"{random_rows}x{random_columns}"
        results.extend(check_matrix(work, name, generated, random_rows, random_columns))
    print("Benchmarks, on their embedded matrices")
    for size in BENCHMARK_SIZES:
        results.append(check_benchmark(work, size))
    return results


def main():
    results = []
    failures = 0
    status = 0

    with tempfile.TemporaryDirectory() as directory:
        results = run_all(Path(directory))
    failures = results.count(False)
    print(f"{len(results) - failures} passed, {failures} failed")
    if failures:
        status = 1
    return status


if __name__ == "__main__":
    sys.exit(main())
