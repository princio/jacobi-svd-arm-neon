M			equ 40
N			equ 30
Bi 			rn 0
Bj 			rn 1
exit_flag	rn 2
i			rn 3
j 			rn 4
LeftWords	rn 5
Mmod4		rn 6
Mrest		rn 7
counter 	rn 8
MtxAdr		rn 9
SvAdr		rn 10
Mx4			rn 11

	AREA jacobi32,CODE, READONLY

	EXPORT jacobiSVD32
jacobiSVD32 PROC
	push		{r4-r11}		; registers preserved for the caller (AAPCS)
	vpush		{d8-d13}
	mov			MtxAdr, r0
	mov			SvAdr, r1
	vldm		r2, {s23}

	mov			counter, #30
	mov 		Mmod4, #M
	mov			Mmod4, Mmod4, asr #2
	mov 		Mrest, #M
	sub			Mrest, Mrest, Mmod4, lsl #2
	mov			Mx4, #M
	lsl			Mx4, Mx4, #2
	mov			Bj, MtxAdr
DoLoop
	mov			exit_flag, #1
	mov			j, #N-1
	mla			Bj, j, Mx4, Bj
JLoop
	sub			i, j, #1
	mov			Bi, Bj
ILoop
	add			Bj, Bj, Mx4
	vmov.f64	d0, #0
	vmov.f64	d1, #0
	vmov.f64	d2, #0
	vmov.f64	d3, #0
	vmov.f64	d4, #0
	vmov.f64	d5, #0
	movs		LeftWords, Mmod4
	beq			BeforeNormsLoopTwoWord
NormsLoopFourWord	; sarebbe il loop_k
	vldmdb		Bi!, {q3}
	vldmdb		Bj!, {q4}
	vmla.f32	q0, q3, q3
	vmla.f32	q1, q4, q4
	vmla.f32	q2, q3, q4
	subs		LeftWords, LeftWords, #1
	bne			NormsLoopFourWord
BeforeNormsLoopTwoWord
	vadd.f32	d0, d0, d1
	vadd.f32	d1, d2, d3
	vadd.f32	d2, d4, d5
	MOV			LeftWords, #M
	ANDS 		LeftWords, LeftWords, #0x02
	beq			BeforeNormsLoopOneWord
	vldmdb		Bi!, {d3}
	vldmdb		Bj!, {d4}
	vmla.f32	d0, d3, d3
	vmla.f32	d1, d4, d4
	vmla.f32	d2, d3, d4
BeforeNormsLoopOneWord
	vadd.f32	s0, s0, s1
	vadd.f32	s1, s2, s3
	vadd.f32	s2, s4, s5
	MOV			LeftWords, #M
	ANDS 		LeftWords, LeftWords, #0x01
	beq			OutNormsLoop
	vldmdb		Bi!, {s3}
	vldmdb		Bj!, {s4}
	vmla.f32	s0, s3, s3
	vmla.f32	s1, s4, s4
	vmla.f32	s2, s3, s4
OutNormsLoop
	add			Bj, Bj, Mx4
	add			Bi, Bi, Mx4
	cmp			exit_flag, #0
	beq			OutLimitCalc
	vabs.f32	s21, s2
	vmul.f32	s22, s0, s1
	vsqrt.f32	s22, s22		;|==Aggiornamento di Exit_Flag==>
	vrecpe.f32	d2, d11			; eps in s22
	vrecps.f32	d3, d2, d11
	vmul.f32	s22, s4, s6
	vmul.f32	s20, s21, s22
	vcmp.f32	s20, s23
	vmrs		apsr_nzcv, fpscr
	movge		exit_flag, #0	;<==Aggiornamento di Exit_Flag==|
OutLimitCalc
	vadd.f32	s2, s2, s2		;||======Calcolo di t======>>
	vrecpe.f32	d2, d1
	vrecps.f32	d3, d2, d1
	vmul.f32	s2, s4, s6
	vsub.f32	s3, s1, s0		; aa-bb
	vmul.f32	s3, s3, s2		; tao=(aa-bb)/(2gg)
	vmul.f32	s4, s3, s3		; s3:tao², s4:t
	vmov.f32	s27, #1
	vadd.f32	s4, s4, s27		; tao²+1
	vsqrt.f32	s4, s4			; sqrt(tao²+1)
	vcmp.f32	s3, #0			; if tao >= 0 (lo metto qui così che posso salvare variBili in s3
	vmrs		apsr_nzcv, fpscr
	vaddge.f32	s4, s3, s4		; then tao+sqrt(1+tao²)
	vsublt.f32	s4, s4, s3		; else sqrt(1+tao²)-tao
	vrecpe.f32	d3, d2
	vrecps.f32	d4, d3, d2
	vmul.f32	s3, s6, s8
	vneglt.f32	s3, s3			; it tao < 0 then t=nego(1/(±tao+sqrt(1+tao²))
								;<<======Calcolo di t======||

	vmov.f32	s27, #1			;||=====Calcolo di c======>>
	vmul.f32	s4, s3, s3		; t²
	vadd.f32	s4, s4, s27		; 1+t²
	vsqrt.f32	s4, s4			; sqrt(1+t²)
	vrecpe.f32	d3, d2
	vrecps.f32	d4, d3, d2
	vmul.f32	s4, s6, s8		;<<=====Calcolo di c=====||
	vmul.f32	s5, s3, s4		;||=====Calcolo di s=====||
	vmov.f32	s6, s20
	movs		LeftWords, Mmod4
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
	subs		LeftWords, LeftWords, #1
	bne			RotationLoopFourWord
BeforeRotationLoopTwoWord
	MOV			LeftWords, #M
	ANDS 		LeftWords, LeftWords, #0x02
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
	MOV			LeftWords, #M
	ANDS 		LeftWords, LeftWords, #0x01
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
	vmov.f64	d0, #0
	vmov.f64	d1, #0
	movs		LeftWords, Mmod4
	beq			BeforeSVLoopTwoWord
SVLoopFourWord
	vldmia		Bi!, {q1}
	vmla.f32	q0, q1, q1
	subs		LeftWords, LeftWords, #1
	bne			SVLoopFourWord
BeforeSVLoopTwoWord
	vadd.f32	d0, d0, d1
	MOV			LeftWords, #M
	ANDS 		LeftWords, LeftWords, #0x02
	beq			BeforeSVLoopOneWord
	vldmia		Bi!, {d1}
	vmla.f32	d0, d1, d1
BeforeSVLoopOneWord
	vadd.f32	s0, s0, s1
	MOV			LeftWords, #M
	ANDS 		LeftWords, LeftWords, #0x01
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
	vpop		{d8-d13}
	pop			{r4-r11}
	ENDP

	BX lr

	END
