/*
 * Runs a routine of src/ on the matrix of jacobi.h, or the C implementation of
 * main.c if an argument is given.
 * Prints: <remaining sweeps> <worst relative error> [clobbered registers]
 */
#include "harness.h"

#define main application_main
#include "main.c"
#undef main

/* main.c expects the Arm Performance Monitoring Unit helpers */
void start_counters(void) {
}

void stop_counters(void) {
}

int read_pmn(int counternb) {
	return 0;
}

int main(int argc, char **argv) {
	int n;
	int sweeps_left;
	double error;
	uint32_t core[SAVED_REGISTERS];
	uint64_t simd[SAVED_REGISTERS];

	for (n = 0; n < SAVED_REGISTERS; n++) {
		core[n] = CORE_PATTERN + n;
		simd[n] = SIMD_PATTERN + n;
	}

	if (argc > 1) {
		sweeps_left = jacobiC();
	} else {
		sweeps_left = abi_call(mtxB, SV, &eps, core, simd);
	}

	error = worst_relative_error(SV, single_values, N);
	printf("%d %.3e", sweeps_left, error);
	for (n = 0; n < SAVED_REGISTERS; n++) {
		if (core[n] != CORE_PATTERN + n) {
			printf(" r%d", 4 + n);
		}
	}
	for (n = 0; n < SAVED_REGISTERS; n++) {
		if (simd[n] != SIMD_PATTERN + n) {
			printf(" d%d", 8 + n);
		}
	}
	printf("\n");
	return 0;
}
