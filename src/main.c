/*
 * hello_world.c
 *
 *  Created on: 07/nov/2016
 *      Author: princio
 */

#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include "jacobi.h"

int i, j, k;
unsigned char scambio;
int counter, tr;
float errore;

extern void start_counters(void);
extern void stop_counters(void);
extern int read_pmn(int counternb);

float printSV() {
	float errore_medio;
	float comodo;
	scambio = 1;
	while (scambio) {
		scambio = 0;
		for (i = 0; i < N - 1; i++) {
			if (SV[i] < SV[i + 1]) {
				comodo = SV[i];
				SV[i] = SV[i + 1];
				SV[i + 1] = comodo;
				scambio = 1;
			}
		}
	}

	printf("\n");
	errore_medio = 0;
	for (i = 0; i < N; i++) {
		comodo = 2 * (fabsf(SV[i] - single_values[i]))
				/ (SV[i] + single_values[i]);
		printf("%2.8f  |  %2.8f  |  %2.8f%%\n", SV[i], single_values[i],
				comodo * 100);
		errore_medio += comodo;
	}
	errore_medio /= N;
	printf("\n");

	return errore_medio;
}

int jacobiC() {
	unsigned char exit_flag;
	float aa = 0, bb = 0, gg = 0;
//	float aa1 = 0, aa2 = 0, aa3 = 0, aa4 = 0;
//	float bb1 = 0, bb2 = 0, bb3 = 0, bb4 = 0;
//	float gg1 = 0, gg2 = 0, gg3 = 0, gg4 = 0;
	float t = 0, c = 0, s = 0;
	counter = 30;
	do {
		exit_flag = 1;
		for (j = N - 1; j > 0; j--) {
			for (i = j - 1; i >= 0; i--) {

				aa = bb = gg = 0;

				for (k = M - 1; k >= 0; k--) {
					aa += mtxA[k][i] * mtxA[k][i];
					bb += mtxA[k][j] * mtxA[k][j];
					gg += mtxA[k][i] * mtxA[k][j];
				}

//				aa4 = aa3 = aa2 = aa1 = 0;
//				bb4 = bb3 = bb2 = bb1 = 0;
//				gg4 = gg3 = gg2 = gg1 = 0;
//
//				for (k = M - 1; k >= 2; k -= 4) {
//					aa4 += mtxA[k - 3][i] * mtxA[k - 3][i];
//					aa3 += mtxA[k - 2][i] * mtxA[k - 2][i];
//					aa2 += mtxA[k - 1][i] * mtxA[k - 1][i];
//					aa1 += mtxA[k][i] * mtxA[k][i];
//					bb4 += mtxA[k - 3][j] * mtxA[k - 3][j];
//					bb3 += mtxA[k - 2][j] * mtxA[k - 2][j];
//					bb2 += mtxA[k - 1][j] * mtxA[k - 1][j];
//					bb1 += mtxA[k][j] * mtxA[k][j];
//					gg4 += mtxA[k - 3][i] * mtxA[k - 3][j];
//					gg3 += mtxA[k - 2][i] * mtxA[k - 2][j];
//					gg2 += mtxA[k - 1][i] * mtxA[k - 1][j];
//					gg1 += mtxA[k][i] * mtxA[k][j];
//				}
//
//				aa4 += aa2;
//				aa3 += aa1;
//				bb4 += bb2;
//				bb3 += bb1;
//				gg4 += gg2;
//				gg3 += gg1;
//
//				aa4 += aa3;
//				bb4 += bb3;
//				gg4 += gg3;
//
//				aa = aa4;
//				bb = bb4;
//				gg = gg4;

				if (exit_flag)
					exit_flag = (fabsf(gg) / sqrt(aa * bb) < eps);

				t = (bb - aa) / (2 * gg);

				t = (t >= 0 ? 1 : -1)
						/ ((t >= 0 ? t : -t) + sqrtf(1 + powf(t, 2)));

				c = 1 / (sqrt(1 + powf(t, 2)));
				s = c * t;

				for (k = M - 1; k >= 0; k--) {
					t = mtxA[k][i];
					mtxA[k][i] = c * t - s * mtxA[k][j];
					mtxA[k][j] = s * t + c * mtxA[k][j];
				}
			}
		}
		--counter;
	} while (!exit_flag && counter >= 0);

	for (j = 0; j < N; j++) {
		SV[j] = 0;
		for (k = 0; k < M; k++) {
			SV[j] += mtxA[k][j] * mtxA[k][j];
		}
		SV[j] = sqrt(SV[j]);
	}
	return counter;
}

int main() {
	int instr_ex = 0;
	start_counters();
	instr_ex = read_pmn(0);
	counter = jacobiSVD64(&mtxB[0], &SV[0], &eps);
	instr_ex = read_pmn(0) - instr_ex;
	stop_counters();

	printf("\nSolo Jacobi:\t%d\n", instr_ex);
	printf("\nTutto:\t%d\n", read_pmn(0));




	/*i = N - 1;
	if (i % 2)
		tr = i * (i - 1) / 2 + i;
	else
		tr = (i + 1) * i / 2;

	printf("\n------------------------------------");
	printf("\n------------------------------------");
	printf("\n\nMatrice %dx%d\n", M, N);
	printf("\n\nEpsilon uguale a: %f", eps);

	start_counters();
	jacobiC();
	stop_counters();

	printf("\n==========C-Function==========\n");
	errore = printSV();
	printf("\nN° cicli i-for avvenuti:\t%d", tr * (30 - counter + 1));
	printf("\nN° cicli do-while avvenuti:\t%d", 30 - counter + 1);
	printf("\nInstructions Executed = %u\n", read_pmn(0));
	printf("\nErrore Medio:%2.8f\n", errore);

	for(i=N; i >= 0; i--) {
		SV[i] = 0;
	}

	counter = jacobiSVD64(&mtxB[0], &SV[0], &eps);
	stop_counters();

	printf("\n======Assembly-64Function======\n");
	errore = printSV();
	printf("\nN° cicli i-for avvenuti:\t%d", tr * (30 - counter + 1));
	printf("\nN° cicli do-while avvenuti:  %d", 30 - counter + 1);
	printf("\nInstructions Executed = %u\n", read_pmn(0));
	printf("\nErrore Medio:%2.8f\n", errore);
*/
	return 0;
}
