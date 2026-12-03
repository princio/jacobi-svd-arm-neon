/*
 * Runs one of the benchmark programs on its embedded matrix.
 * Prints: <worst relative error>
 */
#include "harness.h"
#include "expected.h"

extern float SV[];

int main(void) {
	uint32_t core[SAVED_REGISTERS] = { 0 };
	uint64_t simd[SAVED_REGISTERS] = { 0 };

	/* a program, not a function: abi_call is only used to protect our registers */
	abi_call(NULL, NULL, NULL, core, simd);
	printf("%.3e\n", worst_relative_error(SV, expected, N));
	return 0;
}
