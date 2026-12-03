M			equ 20
N			equ 15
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

	AREA main,CODE
	ENTRY
	mov 		r10,#0x00500000
	mcr			p15,0,r10,c1,c0,2
	mov			r10,#0x40000000
	vmsr		fpexc,r10

	ldr			MtxAdr, =B
	ldr			SvAdr, =SV
	ldr 		r0, =MYEPS
	vldmia		r0, {s0}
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
	mov			pc, #0


	AREA	DATA

SUM dcd 0

;$
B		dcd 0x3f8c3b77
		dcd 0xbfa6b902
		dcd 0x3f966951
		dcd 0xbfac128e
		dcd 0xbf10e693
		dcd 0x3ec741fd
		dcd 0x3ff0583e
		dcd 0x3f2275c7
		dcd 0x3f4b13e0
		dcd 0x3f5b0575
		dcd 0xbfc54bcf
		dcd 0x3e9ec493
		dcd 0x3ec8f828
		dcd 0x3f8cb257
		dcd 0x3faf5598
		dcd 0xbefc7ac1
		dcd 0xbe8b67db
		dcd 0xbf04ca4f
		dcd 0xbf97f3fa
		dcd 0x3f165c6f
		dcd 0x3f09eb9d
		dcd 0x3f6b7b39
		dcd 0xbdd334c7
		dcd 0xbf8ce538
		dcd 0x3d9c2935
		dcd 0xbfade8fc
		dcd 0xbe41f3c9
		dcd 0xbf45f7b1
		dcd 0xbfaeeb78
		dcd 0x3ec90873
		dcd 0x3ffa8adb
		dcd 0x3efaf850
		dcd 0x3df51e48
		dcd 0xbed7abbe
		dcd 0x3ed26a0f
		dcd 0xbf349b0e
		dcd 0x3dbf6603
		dcd 0xbf091d60
		dcd 0x3f755074
		dcd 0x3f1e87ce
		dcd 0x3f5f98fb
		dcd 0x3ee6b0e3
		dcd 0x3e79ef5c
		dcd 0xbd94e323
		dcd 0x3e06366d
		dcd 0xbe5939d4
		dcd 0xbf94974d
		dcd 0x3f2ef47f
		dcd 0xbf994638
		dcd 0x3f27048d
		dcd 0x3f1bb2f4
		dcd 0xbf439415
		dcd 0x3f9f7701
		dcd 0xbf3cae25
		dcd 0xbf0d9964
		dcd 0xbf9bdea1
		dcd 0x3f8523e1
		dcd 0x3f7b3696
		dcd 0x3f472171
		dcd 0xbf9d4e1b
		dcd 0x3eb8c638
		dcd 0x3ec79b39
		dcd 0xbfca37f9
		dcd 0x3fceec82
		dcd 0xbe5caaec
		dcd 0x3fbde750
		dcd 0xbda427e5
		dcd 0xbdd5b123
		dcd 0xbe2ff58e
		dcd 0x3f8988b3
		dcd 0x3f830f24
		dcd 0xbf7ed969
		dcd 0x3f59270b
		dcd 0xbf458b0c
		dcd 0x3f1504d2
		dcd 0x3e966cae
		dcd 0xbf080cf1
		dcd 0xbedb2cdd
		dcd 0xbf7a6327
		dcd 0xbfa535df
		dcd 0x3b2e8191
		dcd 0x3e96a5e8
		dcd 0xbcd670ff
		dcd 0x3f7e6f25
		dcd 0x3f9b57b5
		dcd 0xbf6e6c88
		dcd 0x3f5b13d8
		dcd 0xbf3b4172
		dcd 0xbfae75dc
		dcd 0xbff04f46
		dcd 0xbf8c86ab
		dcd 0x3f233bf8
		dcd 0xbf980d2e
		dcd 0xbea149fe
		dcd 0xbd9a287c
		dcd 0x3de59f75
		dcd 0xbf7ed482
		dcd 0x3fcca374
		dcd 0x3f608e88
		dcd 0x3fdbfc38
		dcd 0x3f844203
		dcd 0x3e4dec9d
		dcd 0x3f41113e
		dcd 0x3fdcc61e
		dcd 0x3f4f4587
		dcd 0xbc2b3769
		dcd 0xbe534454
		dcd 0x3f532a80
		dcd 0x3f6e0840
		dcd 0x3f32b193
		dcd 0x3fb0c101
		dcd 0x3ef5add6
		dcd 0x3e6aa689
		dcd 0x3f2f6667
		dcd 0x3e968080
		dcd 0x3f347a8b
		dcd 0xbc900a1c
		dcd 0x3ff029bc
		dcd 0xbf03aefd
		dcd 0xbde14121
		dcd 0x3f0f78eb
		dcd 0xbed33045
		dcd 0xbfde0d70
		dcd 0x3f3f3da8
		dcd 0xbf207abd
		dcd 0x3e6b7626
		dcd 0xbe69a21b
		dcd 0xbefe7a94
		dcd 0x403c83fa
		dcd 0xc01b81cd
		dcd 0xbf743073
		dcd 0xbf975ae2
		dcd 0x3de851f6
		dcd 0xbecadc6d
		dcd 0xbee9321d
		dcd 0xbfaf5a07
		dcd 0x3e4af0b1
		dcd 0xbde9e792
		dcd 0xbfd22cf9
		dcd 0xbf9f3304
		dcd 0xbb63ff72
		dcd 0x3f602c06
		dcd 0x3fc21ce9
		dcd 0x3e88df3f
		dcd 0x3f17a470
		dcd 0xbfd5993e
		dcd 0x3ebead6f
		dcd 0xbf9cb7be
		dcd 0xbf3d63c0
		dcd 0xbeb865ef
		dcd 0x3f9bf4ce
		dcd 0x3f0e81a5
		dcd 0xbf050d44
		dcd 0x3e9295b9
		dcd 0xbfda9050
		dcd 0x3fa7f8d0
		dcd 0x3ec14362
		dcd 0xbe3f346f
		dcd 0x3fdd9b72
		dcd 0xbf0dd6d1
		dcd 0xbf09684c
		dcd 0xbfa713fe
		dcd 0xbe3ca1c8
		dcd 0xbd4ee29d
		dcd 0x3dc0bbde
		dcd 0xbf8b0404
		dcd 0x3f2e95a7
		dcd 0xbf602736
		dcd 0x3e03528b
		dcd 0xbf12eec6
		dcd 0xbbfc6ce1
		dcd 0x3ef4f33d
		dcd 0x3fa303ed
		dcd 0x3faf1b39
		dcd 0xbf409661
		dcd 0xbda5354c
		dcd 0x3f405445
		dcd 0x3f1e48cd
		dcd 0x3ed89778
		dcd 0x3f8fe1b2
		dcd 0xbcf88e92
		dcd 0x3e6db9ec
		dcd 0xbf07890d
		dcd 0x3dc6d8a6
		dcd 0x3d58cd2c
		dcd 0xc003c353
		dcd 0x3f6b9714
		dcd 0x403f7871
		dcd 0x3ec33233
		dcd 0xbe7ea3a7
		dcd 0x3eb170ab
		dcd 0x3f0ca60f
		dcd 0xbf988115
		dcd 0x3e48241d
		dcd 0xbd467bf9
		dcd 0xbe7d7972
		dcd 0xbfa035e2
		dcd 0xbec6523e
		dcd 0xbf9c2fbe
		dcd 0x3f92ff33
		dcd 0xbf86d897
		dcd 0xbe6f8150
		dcd 0xbfa5413f
		dcd 0x3f6f555d
		dcd 0x3f8d273e
		dcd 0xbebc9f58
		dcd 0xbe2db40e
		dcd 0xbf8ee14e
		dcd 0xbf02797d
		dcd 0xbfe329fe
		dcd 0x3f2838f9
		dcd 0xbf0fec71
		dcd 0x3e3e305d
		dcd 0xbe723d80
		dcd 0xbf6a2889
		dcd 0x3db49bc9
		dcd 0xbf19582f
		dcd 0xbf8101fb
		dcd 0xbf17695c
		dcd 0x3f998a5e
		dcd 0x3f0d8df3
		dcd 0x3ec71bdc
		dcd 0x3f5cb283
		dcd 0x3f96de06
		dcd 0xbef59598
		dcd 0x3d9dfeee
		dcd 0x3f679fcf
		dcd 0xbefe9751
		dcd 0x3f0dffc7
		dcd 0x3f8624b6
		dcd 0xbf1555de
		dcd 0xbeb1eb2d
		dcd 0xbf64afd3
		dcd 0xbfe3f8f8
		dcd 0xbe88cf53
		dcd 0xbf64546a
		dcd 0xbeeb7252
		dcd 0xbf1dabaa
		dcd 0x3fef75df
		dcd 0xbf625c13
		dcd 0x3f400df7
		dcd 0x3f1caf2a
		dcd 0xbf0811ae
		dcd 0x3e987871
		dcd 0x3e887d07
		dcd 0xbe95e8ec
		dcd 0x3e47b040
		dcd 0xbf395ce1
		dcd 0xbed0a17f
		dcd 0xbfbd46ea
		dcd 0xbeb1f3f9
		dcd 0x3dc2413e
		dcd 0x3f3f97c6
		dcd 0x3fa83e52
		dcd 0x3dbd079c
		dcd 0x3f9aa08d
		dcd 0x3f28df45
		dcd 0xbff2d01f
		dcd 0x40189ca5
		dcd 0xbd6ba66f
		dcd 0xbef9c504
		dcd 0xbfee513d
		dcd 0xbe186801
		dcd 0xbf1e3de7
		dcd 0x3ff15ae9
		dcd 0x3d378728
		dcd 0xbf824b4b
		dcd 0xbe9f5281
		dcd 0x3f9a80e5
		dcd 0xbf316254
		dcd 0x3e9398ca
		dcd 0xbe5b8de8
		dcd 0xbf0f2424
		dcd 0x3fd2a255
		dcd 0x3fd882eb
		dcd 0x3f7a29bf
		dcd 0xbe96da15
		dcd 0x3fc92efc
		dcd 0x3e86b20e
		dcd 0x3fb03d4c
		dcd 0xbf8c7758
		dcd 0xbf5e9a2a
		dcd 0x3f984344
		dcd 0xbe240364
		dcd 0x3fc230de
		dcd 0xbf129803
		dcd 0xbe26fccc
		dcd 0xbbb66314
		dcd 0x3f845c35
		dcd 0x40582f19
		dcd 0xbe975a90
		dcd 0xc001f61a
		dcd 0xbf088743
		dcd 0x401c9b47
		dcd 0xbea1cc10
		dcd 0x3f7be092
		dcd 0x3e28be05
		dcd 0x3df6cc90
		dcd 0x40144070
		dcd 0xbf88f18f
MYEPS	dcd 0x358637bd

SV		space 60
	END


;|  1.09556 |  0.53875 |  0.87343 |  0.36089 |  0.00266 |  1.03326 |  0.56044 | -0.00348 | -0.53675 | -0.03034 | -1.05348 |  0.55295 |  0.75021 | -0.48783 | -1.09739 |
;| -1.30252 |  0.91985 |  0.45057 |  0.38986 |  0.29423 |  0.20110 | -0.41248 |  0.87567 | -1.30530 |  0.23215 | -0.23389 |  0.38888 |  0.61205 | -1.86185 | -0.86954 |
;|  1.17509 | -0.10313 |  0.24408 | -1.57983 | -0.02618 |  0.75417 | -1.73479 |  1.51651 | -0.18421 | -0.52943 | -1.29105 |  0.86210 | -0.53152 | -0.14883 |  1.18955 |
;| -1.34432 | -1.10075 | -0.07270 |  1.61659 |  0.99388 |  1.72480 |  0.74703 |  0.26733 | -0.05051 |  0.09709 |  0.93490 |  1.17865 |  0.29779 | -0.61813 | -0.16017 |
;| -0.56602 |  0.07625 |  0.13107 | -0.21550 |  1.21361 |  0.80965 | -0.62687 |  0.59235 |  0.09411 |  0.05293 |  1.10276 | -0.47966 |  0.26658 |  1.88559 |  1.51712 |
;|  0.38918 | -1.35867 | -0.21213 |  1.48362 | -0.93134 | -0.01045 |  0.22994 | -1.66874 | -1.08606 | -2.05880 | -0.36840 |  0.07715 | -0.29279 |  0.04481 | -0.57263 |
;|  1.87769 | -0.18941 | -1.16087 | -0.08015 |  0.85577 | -0.20632 | -0.22816 |  0.37242 |  0.68197 |  0.92027 | -0.16963 |  0.90478 |  0.19501 | -1.01792 | -0.16307 |
;|  0.63461 | -0.77331 |  0.68342 | -0.10434 | -0.73147 |  0.82487 | -0.49703 | -1.22436 | -0.87560 |  2.99173 | -1.11625 | -0.49725 | -0.72407 | -0.31118 | -0.00557 |
;|  0.79327 | -1.36656 | -1.19746 | -0.17184 | -1.36297 |  0.92981 |  2.94556 | -0.73980 |  0.12824 |  0.38124 | -0.50967 |  0.55468 | -0.40748 |  1.20706 |  1.03406 |
;|  0.85555 |  0.39264 |  0.65241 |  1.07448 | -1.87742 |  0.69802 | -2.42980 | -0.36015 | -0.57396 | -0.24867 | -1.77472 |  1.04800 | -1.47873 | -0.69291 |  3.37787 |
;| -1.54138 |  1.95736 |  0.60820 |  1.02390 | -1.09786 |  1.38089 | -0.95386 |  1.21841 | -0.00770 |  0.34656 |  0.65712 | -0.58334 | -0.34756 |  0.28828 | -0.29561 |
;|  0.31009 |  0.49018 | -0.76398 | -0.99550 |  0.63763 |  0.47984 | -1.18246 |  0.55667 |  0.47842 |  0.54941 | -0.56220 | -0.34750 |  0.09485 | -0.21441 | -2.03065 |
;|  0.39252 |  0.11969 |  1.24582 |  0.84825 | -1.18790 |  0.22915 |  0.11344 | -0.51973 |  1.27356 | -1.19144 |  0.18573 | -0.89331 |  0.74841 | -0.55915 | -0.53331 |
;|  1.09919 | -0.42123 | -0.73703 | -0.77165 | -0.31502 |  0.68516 | -0.39621 |  0.28630 |  1.36802 |  0.19545 | -0.23656 | -1.78104 |  1.31440 |  1.64558 |  2.44698 |
;|  1.36980 |  0.41097 | -0.55312 |  0.58210 | -0.07527 |  0.29395 | -0.45546 | -1.70753 | -0.75229 | -0.04846 | -0.91468 | -0.26721 |  0.09230 |  1.69150 | -0.31601 |
;| -0.49312 | -0.70549 | -1.21773 |  0.29380 |  0.11212 |  0.70499 | -1.36993 |  1.31228 | -0.08067 | -0.24753 |  0.08819 | -0.89191 |  1.20802 |  0.97720 |  0.98390 |
;| -0.27228 |  0.09346 |  1.04016 | -0.53145 | -0.99543 | -0.01758 |  0.19818 |  0.37747 |  0.75129 | -1.25164 | -0.59900 | -0.45986 |  0.65966 | -0.29463 |  0.16479 |
;| -0.51871 | -0.53560 |  0.98130 | -0.42808 |  1.59874 |  1.87627 | -0.11421 | -0.18672 |  0.61830 | -0.38735 | -1.00787 | -0.61590 | -1.89698 |  1.57175 |  0.12051 |
;| -1.18713 |  0.95826 |  0.77785 | -0.97808 |  0.87717 | -0.51439 | -1.64200 |  1.73131 |  0.42303 | -1.22021 | -0.59145 |  1.87078 |  2.38456 |  0.26308 |  2.31643 |
;|  0.58735 |  0.61926 | -1.22895 | -1.29071 |  1.71863 | -0.10999 | -1.24374 | -0.55406 |  1.12408 |  1.14841 |  1.19954 | -0.88422 | -0.05753 |  1.37687 | -1.06987 |


;|  7.463037 |  6.777593 |  6.604361 |  5.514830 |  4.911422 |  4.419374 |  3.900274 |  3.651079 |  3.339138 |  2.820289 |  2.582997 |  2.497818 |  1.494377 |  1.226878 |  0.763458 |
