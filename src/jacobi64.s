M			equ 40
N			equ 30
Bi 			rn 0
Bj 			rn 1
exit_flag	rn 2
i			rn 3
j 			rn 4
k			rn 5
Mmod4		rn 6
counter 	rn 7
MtxAdr		rn 8
SvAdr		rn 9
Mx4			rn 10

	AREA jacobi64,CODE, READONLY

	EXPORT jacobiSVD64
jacobiSVD64 PROC
	push		{r4-r11}		; registers preserved for the caller (AAPCS)
	vpush		{d8-d9}
	mov			MtxAdr, r0
	mov			SvAdr, r1
	vldm		r2, {s0}
	vcvt.f64.f32 d31, s0

	mov			Mx4, #M
	lsl			Mx4, Mx4, #2
	mov			r12, #0
	mov			counter, #30
	mov 		Mmod4, #M
	mov			Mmod4, Mmod4, asr #2

	mov			Bj, MtxAdr
DoLoop
	mov			exit_flag, #1
	mov			j, #N-1
	mla			Bj, j, Mx4, Bj
JLoop
	sub			i, j, #1
	mov			Bi, Bj
ILoop
	add			r12, #1
	add			Bj, Bj, Mx4
	vmov.f64	q0, #0
	vmov.f64	q1, #0
	vmov.f64	q2, #0
	movs		k, Mmod4
	beq			OutNormsLoopFourWord
NormsLoopFourWord	; sarebbe il loop_k
	vldmdb		Bi!, {q3}
	vldmdb		Bj!, {q4}
	vmla.f32	q0, q3, q3
	vmla.f32	q1, q4, q4
	vmla.f32	q2, q3, q4
	subs		k, k, #1
	bne			NormsLoopFourWord
OutNormsLoopFourWord
	vadd.f32	d0, d0, d1
	vadd.f32	d1, d2, d3
	vadd.f32	d2, d4, d5
	MOV			k, #M
	ANDS 		r11, k, #0x02
	beq			NoRestOfTwo
	vldmdb		Bi!, {d3}
	vldmdb		Bj!, {d4}
	vmla.f32	d0, d3, d3
	vmla.f32	d1, d4, d4
	vmla.f32	d2, d3, d4
NoRestOfTwo
	vadd.f32	s0, s0, s1
	vadd.f32	s1, s2, s3
	vadd.f32	s2, s4, s5
	ANDS 		k, k, #0x01
	beq			OutNormsLoop
	vldmdb		Bi!, {s3}
	vldmdb		Bj!, {s4}
	vmla.f32	s0, s3, s3
	vmla.f32	s1, s4, s4
	vmla.f32	s2, s3, s4
OutNormsLoop
	add			Bj, Bj, Mx4
	add			Bi, Bi, Mx4

	vcvt.f64.f32 d2, s2
	vcvt.f64.f32 d1, s1
	vcvt.f64.f32 d0, s0

	cmp			exit_flag, #0
	beq			OutLimitCalc
								;|==Aggiornamento di Exit_Flag==>
	vabs.f64	d4, d2			; abs(gg)
	vmul.f64	d5, d0, d1		; a*b
	vsqrt.f64	d5, d5			; sqrt(a*b)
	vdiv.f64	d4, d4, d5
	vcmp.f64	d4, d31			; eps in s23

	vmrs		apsr_nzcv, fpscr
	movge		exit_flag, #0	;<==Aggiornamento di Exit_Flag==|
OutLimitCalc
								;||======Calcolo di t======>>
	vadd.f64	d4, d2, d2		; 2gg
	vsub.f64	d3, d1, d0		; bb-aa
	vdiv.f64    d3, d3, d4		; tao=(bb-aa)/(2gg)
	vmul.f64	d4, d3, d3		; d4:tao²
	vmov.f64	d5, #1
	vadd.f64	d4, d4, d5		; tao²+1
	vsqrt.f64	d4, d4			; sqrt(tao²+1)
	vcmp.f64	d3, #0			; if tao >= 0 (lo metto qui così che posso salvare variBili in s3
	vmrs		apsr_nzcv, fpscr
	vaddge.f64	d4, d3, d4		; then tao+sqrt(1+tao²)
	vsublt.f64	d4, d4, d3		; else sqrt(1+tao²)-tao
	vdiv.f64	d3, d5, d4		; sovrascrivo tao(d3) con t
	vneglt.f64	d3, d3			; it tao < 0 then t=nego(1/(±tao+sqrt(1+tao²))
								;<<======Calcolo di t======||

								;||=====Calcolo di c======>>
	vmul.f64	d4, d3, d3		; t²
	vadd.f64	d4, d4, d5		; 1+t²
	vsqrt.f64	d4, d4			; sqrt(1+t²)
	vdiv.f64	d4, d5, d4		; 1/sqrt(1+t²)
	vmul.f64	d5, d3, d4		;||=====Calcolo di s=====||
								; t:s3|c:s4|s:s5|
	vcvt.f32.f64 s0, d0
	vcvt.f32.f64 s1, d1
	vcvt.f32.f64 s2, d2
	vcvt.f32.f64 s3, d3
	vcvt.f32.f64 s4, d4
	vcvt.f32.f64 s5, d5
	movs		k, Mmod4
	beq			BeforeRotationLoopTwoWord
RotationLoopFourWord	; sarebbe il loop_k
	vldmdb		Bi!, {q3}		; t=mtxA[k][i];
	vldmdb		Bj!, {q4}
	vmul.f32	q2, q3, d2[0]	; t * c
	vmls.f32	q2, q4, d2[1]	; t * c - mtxA[k][j] * s
	vstmia		Bi, {q2}		; mtxA[k][i]=c * t - s * mtxA[k][j]
	vmul.f32	q2, q3, d2[1]	; t * s
	vmla.f32	q2, q4, d2[0]	; t * s + mtxA[k][j] * c
	vstmia		Bj, {q2}		; mtxA[k][i]=c * t - s * mtxA[k][j]
	subs		k, k, #1
	bne			RotationLoopFourWord
BeforeRotationLoopTwoWord
	MOV			k, #M
	ANDS 		r11, k, #0x02
	beq			BeforeRotationLoopOneWord
	vldmdb		Bi!, {d4}
	vldmdb		Bj!, {d5}
	vmul.f32	d3, d4, d2[0]	; t * c
	vmls.f32	d3, d5, d2[1]	; t * c - mtxA[k][j] * s
	vstmia		Bi, {d3}		; mtxA[k][i]=c * t - s * mtxA[k][j]
	vmul.f32	d3, d4, d2[1]	; t * s
	vmla.f32	d3, d5, d2[0]	; t * s + mtxA[k][j] * c
	vstmia		Bj, {d3}		; mtxA[k][i]=c * t - s * mtxA[k][j]
BeforeRotationLoopOneWord
	ANDS 		r11, k, #0x01
	beq			OutRotationLoop
	vldmdb		Bi!, {s7}
	vldmdb		Bj!, {s8}
	vmul.f32	s6, s7, s4		; t * c
	vmls.f32	s6, s8, s5		; t * c - mtxA[k][j] * s
	vstm		Bi, {s6}		; mtxA[k][i]=c * t - s * mtxA[k][j]
	vmul.f32	s6, s7, s5		; t * s
	vmla.f32	s6, s8, s4		; t * s + mtxA[k][j] * c
	vstm		Bj, {s6}		; mtxA[k][i]=c * t - s * mtxA[k][j]
OutRotationLoop
	subs		i, i, #1
	bge			ILoop
	sub			Bj, Bj, Mx4
	subs		j, j, #1
	bgt			JLoop
	cmp			exit_flag, #1
	beq			OutDoLoop
	subs		counter, #1
	bgt 		DoLoop
OutDoLoop
	mov			j, #N
	mov			Bj, SvAdr
	mov			Bi, MtxAdr
SVLoop
	vmov.f64	q0, #0
	movs		k, Mmod4
	beq			BeforeSVLoopTwoWord
SVLoopFourWord
	vldmia		Bi!, {q1}
	vmla.f32	q0, q1, q1
	subs		k, k, #1
	bne			SVLoopFourWord
BeforeSVLoopTwoWord
	vadd.f32	d0, d0, d1
	MOV			k, #M
	ANDS 		r11, k, #0x02
	beq			BeforeSVLoopOneWord
	vldmia		Bi!, {d1}
	vmla.f32	d0, d1, d1
BeforeSVLoopOneWord
	vadd.f32	s0, s0, s1
	ANDS 		r11, k, #0x01
	beq			SVLoopEnd
	vldmia		Bi!, {s1}
	vmla.f32	s0, s1, s1
SVLoopEnd
	vsqrt.f32	s0, s0
	vstm		Bj!, {s0}
	subs		j, j, #1
	bgt			SVLoop
ExitJacobi
	mov			r0, counter
	vpop		{d8-d9}
	pop			{r4-r11}
	ENDP

	BX lr

	END
