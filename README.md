# One-Sided Jacobi SVD on ARM NEON

**Singular values of a matrix, computed by a routine hand-written in ARM NEON assembly for the Cortex-A9: in the 2016 measurements, up to 31.5× fewer instructions than the C implementation of the same algorithm.**

`ARM assembly` · `NEON SIMD` · `VFP` · `Cortex-A9` · `C` · `Arm DS-5` · `PMU / Trace32` · `Octave`

Course project for *Embedded Systems Design*, Master's degree in Electronic Engineering, Università Politecnica delle Marche, academic year 2016/2017.  
**[Read the project report (in Italian)](docs/jacobi-svd-arm-neon-report-it.pdf)**

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/img/speedup-dark.svg">
  <img alt="C instructions divided by assembly instructions: 15.8 for 8x6, 21.3 for 20x15, 24.9 for 40x30, 30.1 for 100x75, 31.5 for 200x150" src="docs/img/speedup-light.svg" width="720">
</picture>

Measured in 2016 on an Arm Fixed Virtual Platform with tolerance `1e-6`, as reported in the project report. These are instruction counts, not execution times, and they have not been measured again after the changes made in 2026.

## In short

- The one-sided Jacobi method rotates pairs of columns until they are orthogonal; their norms are the singular values.
- Norms, dot product and rotation are vectorized with NEON, four single-precision values per instruction.
- A C implementation of the same algorithm serves as the reference, and Octave scripts generate the test matrices.

<details>
<summary><b>The algorithm</b></summary>

The singular values of `A` are the square roots of the eigenvalues of `AᵀA`. The one-sided Jacobi method finds them without ever building `AᵀA`:

1. For each pair of columns `(i, j)`, compute `α = aᵢ·aᵢ`, `β = aⱼ·aⱼ` and `γ = aᵢ·aⱼ`.
2. Derive the rotation `(c, s)` that makes the two columns orthogonal.
3. Apply the rotation to the columns of `A`.
4. Repeat the sweep until `|γ| / √(αβ)` is below the tolerance for every pair, or the sweep limit is reached.

The singular values are then the norms of the columns.

</details>

<details>
<summary><b>Detailed results</b></summary>

| Matrix  |             C |    Assembly | C / Assembly | Sweeps (assembly) | Precision |
| ------- | ------------: | ----------: | -----------: | ----------------: | --------: |
| 8x6     |       117,967 |       7,469 |        15.8x |                 4 |    1e-5 % |
| 20x15   |     1,971,797 |      92,638 |        21.3x |                 5 |    1e-5 % |
| 40x30   |    19,978,659 |     802,964 |        24.9x |                 7 |  1.4e-5 % |
| 100x75  |   364,616,373 |  12,120,498 |        30.1x |                 8 |  2.4e-5 % |
| 200x150 | 3,206,921,105 | 101,702,031 |        31.5x |                 9 |  4.9e-5 % |

</details>

<details>
<summary><b>A look at the code</b></summary>

The inner loop of [`jacobi64.s`](src/jacobi64.s) applies the rotation `(c, s)` to two columns, four rows per iteration (comments translated for this page):

```armasm
RotationLoopFourWord
        vldmdb      Bi!, {q3}           ; load four elements of column i
        vldmdb      Bj!, {q4}           ; load four elements of column j
        vmul.f32    q2, q3, d2[0]       ; ai * c
        vmls.f32    q2, q4, d2[1]       ; ai * c - aj * s
        vstmia      Bi, {q2}            ; store the new column i
        vmul.f32    q2, q3, d2[1]       ; ai * s
        vmla.f32    q2, q4, d2[0]       ; ai * s + aj * c
        vstmia      Bj, {q2}            ; store the new column j
        subs        k, k, #1
        bne         RotationLoopFourWord
```

Ten instructions rotate four rows of both columns.

</details>

<details>
<summary><b>Repository layout</b></summary>

| Folder        | Content                                                                    |
| ------------- | -------------------------------------------------------------------------- |
| `src/`        | Main DS-5 project: C program and assembly routines                         |
| `benchmarks/` | Assembly-only DS-5 projects with embedded matrices, used with Trace32      |
| `octave/`     | Test-data generators and algorithm prototypes                              |
| `docs/`       | Project report                                                             |
| `test/`       | Tests of the routines under QEMU, in Docker                                |

</details>

<details>
<summary><b>Building</b></summary>

The projects were developed with Arm DS-5 (`armasm` syntax) and date from 2016. They have not been rebuilt with DS-5 since the repository was reorganized.

Some files come from Arm's bare-metal examples and are not redistributed here:

| File                                           | Origin                                                   |
| ---------------------------------------------- | -------------------------------------------------------- |
| `startup.s`, `scatter.scat`                    | Cortex-A9 bare-metal example                             |
| `v7_pmu.s`, `v7_pmu.h`, `counter_config.c`     | Performance Monitoring Unit example for Cortex-A/R       |

Copy them from your Arm toolchain examples into `src/` (and `scatter.scat` into each benchmark folder), then set the scatter file path in the linker settings of the project. `counter_config.c` must provide the `start_counters()` and `stop_counters()` functions used by `main.c`.

</details>

<details>
<summary><b>Tests</b></summary>

No DS-5 needed: with Docker installed, `./test/run.sh` translates the assembly to GNU syntax, runs it under QEMU and checks the singular values and the preservation of the registers required by the Arm calling convention. It does not verify the DS-5 build or the instruction counts above.

</details>

<details>
<summary><b>Test data</b></summary>

The scripts in `octave/` use Octave syntax and must be run from that folder:

- `editFilesForC` regenerates `src/jacobi.h` and updates the matrix size in `src/jacobi64.s`;
- `editFilesForSingleAssemblerFile` rewrites the matrix embedded in one of the benchmark projects.

The scripts are kept as written in 2016: `ScriptEditFileForSingleImplementation.m` still refers to the second function by an older name.

</details>

## Use of AI

The C and assembly implementations, the Octave scripts and the report were written in 2016. In December 2026 [Claude Code](https://claude.com/claude-code), Anthropic's AI coding assistant, was used at the author's request to prepare this repository:

- **Organization:** moved the files into the current folders, renamed the report and updated the paths in three Octave scripts.
- **Git history:** the project was not under version control in 2016. It was published in 2026 as a single commit, prepared with the assistant.
- **Documentation:** wrote this README, drew its chart from the 2016 figures, wrote the `.gitignore` and added the license files.
- **Maintenance:** made a few small fixes to the code and wrote the tests in `test/`.

## Author

Lorenzo Principi

## License

The code is released under the [MIT License](LICENSE). The project report in `docs/` is excluded: all rights reserved.
