#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define SAVED_REGISTERS 8
#define CORE_PATTERN 0xA5A50000u
#define SIMD_PATTERN 0x5A5A5A5A00000000ull

extern int abi_call(float *matrix, float *sv, float *eps, uint32_t *core, uint64_t *simd);

static int descending(const void *a, const void *b) {
	const float x = *(const float *) a;
	const float y = *(const float *) b;

	return (x < y) - (x > y);
}

/* Sorts both arrays, then compares them. NaN if any value is not a number. */
static double worst_relative_error(float *found, float *expected, int count) {
	int n;
	double error;
	double worst = 0;

	qsort(found, count, sizeof(float), descending);
	qsort(expected, count, sizeof(float), descending);
	for (n = 0; n < count; n++) {
		error = fabs((double) found[n] - expected[n]) / expected[n];
		if (isnan(error)) {
			worst = error;
			break;
		}
		if (error > worst) {
			worst = error;
		}
	}
	return worst;
}
