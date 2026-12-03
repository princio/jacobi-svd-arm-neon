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

	AREA main,CODE
	ENTRY
	mov 		r10,#0x00500000
	mcr			p15,0,r10,c1,c0,2
	mov			r10,#0x40000000
	vmsr		fpexc,r10

	ldr			MtxAdr, =B
	ldr			SvAdr, =SV
	ldr 		r0, =MYEPS
	vldm		r0, {s0}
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
B		dcd 0x3ee04431
		dcd 0xbed8c7ea
		dcd 0xbe8cf01e
		dcd 0x3ebc29e3
		dcd 0x3d3d599e
		dcd 0xbbdd6539
		dcd 0x3f7e9f51
		dcd 0x3f602989
		dcd 0x3fbb7cac
		dcd 0xbfd989bb
		dcd 0xbfab5954
		dcd 0x3e0fcd69
		dcd 0xbe6efca3
		dcd 0xbf9dbb9b
		dcd 0xbe7107d2
		dcd 0xc004b0dd
		dcd 0xbfc2836b
		dcd 0x3f9bb4f8
		dcd 0x3fc9d48f
		dcd 0x3ea4cdfa
		dcd 0xbdc915ed
		dcd 0xbd1e6a3f
		dcd 0xbfd47f38
		dcd 0x3f5bc787
		dcd 0x3fc4127c
		dcd 0xbf8b7a42
		dcd 0xbf3ffc7a
		dcd 0xbeb6e299
		dcd 0xbf3597a6
		dcd 0xbfc79243
		dcd 0x3fbd45ed
		dcd 0x3eefa5fa
		dcd 0xbf9d7a02
		dcd 0xbee70d0e
		dcd 0x3f06c086
		dcd 0x3f80586f
		dcd 0x3f6f76f0
		dcd 0xbfbd3c35
		dcd 0xbd41eb3d
		dcd 0xbe59d943
		dcd 0x3f48553c
		dcd 0xbe0de9ac
		dcd 0xbf8b2395
		dcd 0xbe870bb8
		dcd 0xbec82a0c
		dcd 0xbebcf151
		dcd 0x3e998f21
		dcd 0x3f39e863
		dcd 0x3f4566ae
		dcd 0x3fc90f63
		dcd 0xbf8ac1e6
		dcd 0x3f131baf
		dcd 0xbceeeb95
		dcd 0x3fa6dc83
		dcd 0x3f6d56e6
		dcd 0xc00b2396
		dcd 0xbf5a09c2
		dcd 0x3f33f624
		dcd 0x3ed2b28c
		dcd 0x3ef59294
		dcd 0xbfc0306c
		dcd 0x3e1bfd73
		dcd 0xbfc6d3dd
		dcd 0x3fb9b859
		dcd 0x40047e04
		dcd 0xbfb7dd82
		dcd 0x3e31f1f2
		dcd 0xbd0098f8
		dcd 0xbf230247
		dcd 0x3ebc6709
		dcd 0xbdc5cf26
		dcd 0xbeb3a923
		dcd 0x3f79c7b3
		dcd 0x3ff36ad7
		dcd 0x3f19915f
		dcd 0xbe100fd0
		dcd 0xbeec14b5
		dcd 0x3f7e7160
		dcd 0x3e290301
		dcd 0xbfdd6c37
		dcd 0x3d383ac4
		dcd 0xbef2cc99
		dcd 0x3f0d068d
		dcd 0xbe16b8da
		dcd 0xbe1a21fb
		dcd 0x3fa62189
		dcd 0xbf33f6ac
		dcd 0xbf06e1d1
		dcd 0xbeb9c50f
		dcd 0xbfe30a7e
		dcd 0xbfa87394
		dcd 0xbf3ea9bb
		dcd 0xbf0aa86b
		dcd 0xc000e47e
		dcd 0xbe896e6d
		dcd 0x3fb64157
		dcd 0xbf3f34ab
		dcd 0x3ee4cebf
		dcd 0x3e086ccc
		dcd 0x3f95c8a9
		dcd 0x3ee668de
		dcd 0xbeb9443b
		dcd 0xbeb5df16
		dcd 0x3e410db5
		dcd 0xbf779bdc
		dcd 0xbdd61c3d
		dcd 0xbfb5f33e
		dcd 0x3f42d82c
		dcd 0x3eacbdd0
		dcd 0xbf6a6b37
		dcd 0xbfb6a9a0
		dcd 0x3fbad28f
		dcd 0xbfaffc10
		dcd 0xbf0b0609
		dcd 0xbe980816
		dcd 0xbe4137fd
		dcd 0x3e88472e
		dcd 0x40032a13
		dcd 0x3f545d87
		dcd 0xbf72861e
		dcd 0xbf158785
		dcd 0x3f33e591
		dcd 0xbf5953a3
		dcd 0xbf4295ff
		dcd 0xbd48700e
		dcd 0x3d9788c8
		dcd 0x3df28e69
		dcd 0xbeefb9b5
		dcd 0xbf6b616b
		dcd 0x3f39c0dc
		dcd 0xbf2920eb
		dcd 0x3ee65b19
		dcd 0xbf955cdf
		dcd 0x3f4da129
		dcd 0xbf146c0b
		dcd 0xbfd91ad7
		dcd 0xbfaaa440
		dcd 0x3e876104
		dcd 0x3f5c8097
		dcd 0xbf3fbdb2
		dcd 0xbf2870a4
		dcd 0xbfe6d955
		dcd 0xbc1cf83a
		dcd 0xbee6cbfc
		dcd 0x3fd5c3ce
		dcd 0x3eac2d49
		dcd 0xbf9616f9
		dcd 0x3f915643
		dcd 0xbe27e1a1
		dcd 0x3e9e0dc3
		dcd 0xbde6dd34
		dcd 0xbfedd339
		dcd 0xbef15205
		dcd 0xbec8543b
		dcd 0x3f020128
		dcd 0x3f43dd5d
		dcd 0xbee620cc
		dcd 0x3fd4a21e
		dcd 0x3f22b11e
		dcd 0xbf3972e6
		dcd 0xbf0644c1
		dcd 0xbf194329
		dcd 0x3f39d248
		dcd 0xbf04ee6e
		dcd 0x3e09ac13
		dcd 0xbe285de6
		dcd 0xbea7d773
		dcd 0x3e039519
		dcd 0x3f1886e5
		dcd 0x3f924a41
		dcd 0x3ef96c9e
		dcd 0xbfbd7ad2
		dcd 0xbf05f12e
		dcd 0xbf940355
		dcd 0xbf379e45
		dcd 0x3faaaa91
		dcd 0x3f98a93e
		dcd 0x3edb6bd2
		dcd 0x3f69a326
		dcd 0x400279d3
		dcd 0xbf99b071
		dcd 0x3f147493
		dcd 0xbfb01eaa
		dcd 0xbfa45422
		dcd 0xbe8f5370
		dcd 0xbf582c6d
		dcd 0xbf0ed7fe
		dcd 0x3f21c1ba
		dcd 0x3f74c732
		dcd 0x3f6f5c98
		dcd 0xbe3e2bf8
		dcd 0x3fa1652d
		dcd 0xbe8fa4b4
		dcd 0xbe351fe7
		dcd 0x3ed34ad3
		dcd 0x3fdf86ee
		dcd 0x3f6aa165
		dcd 0xbfe1bb82
		dcd 0x3f7232fe
		dcd 0xbfa7247f
		dcd 0x3fb8ce42
		dcd 0xbfeb111e
		dcd 0xbf1e6a0f
		dcd 0x3e8bdeb5
		dcd 0xbf5766e4
		dcd 0xbec0ab03
		dcd 0x3e0083c4
		dcd 0x3e12aa89
		dcd 0x3cb786d2
		dcd 0x3f7be343
		dcd 0x3d36e843
		dcd 0xbf156153
		dcd 0x3f3e62cf
		dcd 0x3ff12e77
		dcd 0xbc3b5abf
		dcd 0xbf7319d2
		dcd 0x3ff48fe6
		dcd 0x3fe37c6c
		dcd 0xbe3b0bc4
		dcd 0xbefa6745
		dcd 0xbf60b3e6
		dcd 0x3eff2615
		dcd 0xbfe60e80
		dcd 0x3f49f8fb
		dcd 0xbf18715a
		dcd 0xbf8e9843
		dcd 0xbdc87e75
		dcd 0x3f3d7abf
		dcd 0x3f507fb1
		dcd 0x3d992a30
		dcd 0xbeb208ea
		dcd 0xbf3f314c
		dcd 0x3e770db3
		dcd 0xbfbfc556
		dcd 0xbfa2edc7
		dcd 0x3fab7f8e
		dcd 0xbf1f6954
		dcd 0x3fbce45b
		dcd 0xbe42a8aa
		dcd 0x3e55f628
		dcd 0x3f795cbc
		dcd 0xbf9a4178
		dcd 0x3f2fade2
		dcd 0x3ef4b6eb
		dcd 0xbf6017d4
		dcd 0xbe4b2635
		dcd 0xbe3d8e2b
		dcd 0xc0060c64
		dcd 0xbd9169ad
		dcd 0xbfed5758
		dcd 0xbf1a5f44
		dcd 0xbf0e512a
		dcd 0xbecd43ac
		dcd 0xbff7498b
		dcd 0x3d85466e
		dcd 0xbfd1c576
		dcd 0xbe489c2d
		dcd 0x3e7e8702
		dcd 0xbb5310d3
		dcd 0xbf443c6f
		dcd 0x3fc2a9a8
		dcd 0x400acdc9
		dcd 0xbe442fdb
		dcd 0x3f9a39aa
		dcd 0xbf940825
		dcd 0xbc28e794
		dcd 0x3d139f99
		dcd 0xbf1d8f28
		dcd 0xbfbf2883
		dcd 0x3f815b89
		dcd 0xbf744c3e
		dcd 0xbf46e42f
		dcd 0xbe954729
		dcd 0x3e800897
		dcd 0xbf647b52
		dcd 0xbec0aa93
		dcd 0xbe969a6a
		dcd 0xbee8f681
		dcd 0xbe4092bc
		dcd 0xbf3acfed
		dcd 0xbf859b0e
		dcd 0xbfa0f521
		dcd 0xbf659fc0
		dcd 0x3ebe6b67
		dcd 0x3f8883d8
		dcd 0xbdb04293
		dcd 0xc02f3ed1
		dcd 0x3f4db4bc
		dcd 0x3f2280e0
		dcd 0x3fa7022c
		dcd 0x3f02f0f7
		dcd 0x3f8fd796
		dcd 0xbf941ff7
		dcd 0xbf7d736d
		dcd 0x3f51d542
		dcd 0x3fb8e997
		dcd 0xbee9ae49
		dcd 0xbf54be16
		dcd 0xbfd4d338
		dcd 0x3f974fee
		dcd 0xbf3276d2
		dcd 0xbcf97713
		dcd 0x3f48e04f
		dcd 0xbfa60a58
		dcd 0xbfcb6b01
		dcd 0x3f16be79
		dcd 0xbe28dc61
		dcd 0xbf90ed4a
		dcd 0xbf89cd2c
		dcd 0xbf1fd6bc
		dcd 0xbdae2922
		dcd 0x3f8abad8
		dcd 0x3fb0bab1
		dcd 0x3ef414d8
		dcd 0x3eacb359
		dcd 0xbe9b9c99
		dcd 0xbeb11d11
		dcd 0xbf8b3e5c
		dcd 0xc017cee4
		dcd 0xbef71d92
		dcd 0xbe898bda
		dcd 0xbfb85446
		dcd 0xbe5200cc
		dcd 0x3fe9adc6
		dcd 0xbf75d3fd
		dcd 0x3f4c6cdb
		dcd 0xbe902e3a
		dcd 0x3faa5bb6
		dcd 0xbf557edd
		dcd 0x3eb91ac8
		dcd 0x3d454819
		dcd 0xbf14bc05
		dcd 0x3f70f3e6
		dcd 0x3fddb6a1
		dcd 0x3d204fe7
		dcd 0xbf21dad4
		dcd 0xbf8b3c81
		dcd 0x3f31a3f6
		dcd 0x3e57e2e2
		dcd 0x3fe33fa4
		dcd 0x3f907dd9
		dcd 0x3f71af01
		dcd 0xbfc9217a
		dcd 0xbf911fdf
		dcd 0x3fe26ce6
		dcd 0x3ec6caa7
		dcd 0xbffd9adc
		dcd 0xbf3005ff
		dcd 0xbf475538
		dcd 0x3df730bc
		dcd 0xbea3c8a7
		dcd 0x3f0b0dc4
		dcd 0x3f4a8a00
		dcd 0xbeef0863
		dcd 0x3fdb2949
		dcd 0x3c8ec4b0
		dcd 0xbeeca2fa
		dcd 0xc059f04a
		dcd 0x3e0a1340
		dcd 0x3e13f2ab
		dcd 0x3f08213f
		dcd 0xbf893ba3
		dcd 0xbffffbfb
		dcd 0x3f64393a
		dcd 0xbefe0a8c
		dcd 0xbf7db4ca
		dcd 0x3ed719c3
		dcd 0x3fb0728b
		dcd 0x3eb548f2
		dcd 0x3f2e6dbb
		dcd 0xbf945293
		dcd 0x3f356aef
		dcd 0x3ef6c5f0
		dcd 0xbf67031e
		dcd 0xbf7022b7
		dcd 0x3f07415d
		dcd 0x3eb07471
		dcd 0x40184ce3
		dcd 0x3f7f933e
		dcd 0xc004ab03
		dcd 0x3eb3b462
		dcd 0xbd9ad125
		dcd 0xbf938b69
		dcd 0x3f8e12e5
		dcd 0x3ebba1b9
		dcd 0x3f761513
		dcd 0x3f8d8bcc
		dcd 0xbfbb5c3a
		dcd 0x3f911e68
		dcd 0xbf919fd3
		dcd 0xbef0c17c
		dcd 0xbfbb3426
		dcd 0xbdee81f0
		dcd 0x3e574abe
		dcd 0xbe61813b
		dcd 0x3dc6c859
		dcd 0xbf1cbfe4
		dcd 0x3e20c971
		dcd 0x3fc34967
		dcd 0x3e95b9d8
		dcd 0xbf1bc1ce
		dcd 0x3fdf99d6
		dcd 0x3f340a77
		dcd 0xc0061b98
		dcd 0x3eaac55c
		dcd 0x40279b13
		dcd 0xbf26b3e8
		dcd 0x3fe7a9cb
		dcd 0xbec2b08e
		dcd 0x4007d957
		dcd 0xbeb82a5c
		dcd 0xbefa9498
		dcd 0x3ef25c80
		dcd 0x3fb31d88
		dcd 0xc010412e
		dcd 0x3f4dd4ee
		dcd 0x3f4dee4c
		dcd 0xbea3f608
		dcd 0x3d684259
		dcd 0x3fdb110a
		dcd 0x3f4a60d8
		dcd 0x3f1b5fa9
		dcd 0x3e2e6c10
		dcd 0x3e06f247
		dcd 0xbe6019df
		dcd 0xbde024a7
		dcd 0x3d04b563
		dcd 0x3eb853cc
		dcd 0xbe9ea2ac
		dcd 0xb9aeab28
		dcd 0x3ef8e10b
		dcd 0xbf9dec0b
		dcd 0xbff882ce
		dcd 0x3f6394e3
		dcd 0xbef32a14
		dcd 0x3f9d34b3
		dcd 0xbf9cbb04
		dcd 0x3f9373ca
		dcd 0xbfc75754
		dcd 0xbf583341
		dcd 0x3cb67ed5
		dcd 0x3eaaaa10
		dcd 0x3fa8e30e
		dcd 0x3f37c92a
		dcd 0xbf9ddfe7
		dcd 0x3f53b017
		dcd 0xbe23bf8a
		dcd 0x3f474489
		dcd 0x3f9b982e
		dcd 0x3e940319
		dcd 0xbfaf6003
		dcd 0xbeca6fb5
		dcd 0xbf2e2a43
		dcd 0xbf096c14
		dcd 0xbfaad94b
		dcd 0x3fb49417
		dcd 0x406f5a1b
		dcd 0x3f60cb82
		dcd 0x3ef102f0
		dcd 0xbd989076
		dcd 0xbf01e980
		dcd 0x3fb9c24a
		dcd 0x3e4153cd
		dcd 0x3ecb3703
		dcd 0x3f386ad4
		dcd 0x3dfbbd1e
		dcd 0xbe5cfc66
		dcd 0xbed3b6e9
		dcd 0xbeee9dda
		dcd 0xbf2a8423
		dcd 0x3e684b26
		dcd 0xbf5563fa
		dcd 0xbe7fb685
		dcd 0xbe5711e9
		dcd 0xc008ede1
		dcd 0x3fabb637
		dcd 0x3f596d21
		dcd 0xbf53a9a4
		dcd 0xbe35d8fb
		dcd 0x3f238352
		dcd 0xbfb0f29c
		dcd 0xbfc031cf
		dcd 0x3fc0281f
		dcd 0x3ec0b87d
		dcd 0xbfcd1d2f
		dcd 0xbf3bca74
		dcd 0xbfb58021
		dcd 0xbf2bcc4d
		dcd 0xbfc07632
		dcd 0xbf1348ce
		dcd 0x3faa7579
		dcd 0x3fa6a3d7
		dcd 0x3da6e7e6
		dcd 0xbdefacc7
		dcd 0x3db7ed20
		dcd 0x3e2254f5
		dcd 0x3fb9e17f
		dcd 0x3e585c69
		dcd 0xbf48d468
		dcd 0x3e1f93dc
		dcd 0xbfb32eb0
		dcd 0xbf0b7cde
		dcd 0xbf1a568f
		dcd 0x3f750333
		dcd 0xbe60033e
		dcd 0xbebebba5
		dcd 0x3f291234
		dcd 0xbfa5578e
		dcd 0x3faa00d7
		dcd 0xbfc92088
		dcd 0x3b1c0c19
		dcd 0xbc5fab64
		dcd 0xbf60271a
		dcd 0x3fb9b278
		dcd 0x3f362d69
		dcd 0x3d6ac359
		dcd 0xbf3d54a9
		dcd 0xbe0e5f83
		dcd 0x3f6c1ea7
		dcd 0xbff95651
		dcd 0x4028c2d3
		dcd 0xbcf461d9
		dcd 0xbed5e562
		dcd 0xc0082bf7
		dcd 0xbf3f5197
		dcd 0xbf382f8e
		dcd 0xbef89143
		dcd 0xbfe7e2dc
		dcd 0xbf10131b
		dcd 0x3fbc5391
		dcd 0xbe9e71fa
		dcd 0xbfca4806
		dcd 0x3f5e43a3
		dcd 0xbf905229
		dcd 0x3e101d2d
		dcd 0xbf417ca9
		dcd 0x3aea9642
		dcd 0x3f6f2972
		dcd 0x3f7a0638
		dcd 0xbe7e11b2
		dcd 0x3f2781d3
		dcd 0xbeb62264
		dcd 0x3e930537
		dcd 0xbee2ef4f
		dcd 0x3f36a4e6
		dcd 0x3f145c1f
		dcd 0x3ffa35fa
		dcd 0xbf1b8518
		dcd 0xbf9b93c4
		dcd 0xbdfdd17d
		dcd 0xbe3da4ff
		dcd 0xbe9dce64
		dcd 0x3f973a96
		dcd 0xbe1a0c85
		dcd 0x3f470581
		dcd 0xbeba6410
		dcd 0xbf60e4fe
		dcd 0x3f8d3611
		dcd 0x3ea86ce5
		dcd 0xbd2d0bea
		dcd 0x3e598e74
		dcd 0x3f6767e1
		dcd 0xbf6d6351
		dcd 0xbedd3ba9
		dcd 0x3ceb06b6
		dcd 0xbe61a928
		dcd 0x3e29c50d
		dcd 0x3f24195b
		dcd 0xbce389fb
		dcd 0x3ef138b0
		dcd 0x3f2193ad
		dcd 0xbed14572
		dcd 0xbffe2b5a
		dcd 0xbf29327f
		dcd 0xbe830612
		dcd 0x3f2b2ef4
		dcd 0x400ca63b
		dcd 0xbdfa584d
		dcd 0xbf3faed3
		dcd 0x3f57574e
		dcd 0x3d4f5e6e
		dcd 0x3e8ee201
		dcd 0x3fc2a31a
		dcd 0x3f5757df
		dcd 0xbf87cda2
		dcd 0xbe9fd643
		dcd 0x3f152edb
		dcd 0xbda43c5f
		dcd 0xbf93b308
		dcd 0x3eeabac3
		dcd 0xbec457c7
		dcd 0xbd1486c2
		dcd 0x3fc10726
		dcd 0x3e7e918a
		dcd 0xbfab1385
		dcd 0x3f8094ae
		dcd 0x3f28795d
		dcd 0x3f042998
		dcd 0xbf9cbdca
		dcd 0x3dbc1cae
		dcd 0x3e93d584
		dcd 0xbf932a55
		dcd 0xbc77c80a
		dcd 0xbebcccab
		dcd 0x3f34f194
		dcd 0x3f5d2596
		dcd 0xbf1f595d
		dcd 0xbfaef918
		dcd 0x3e8acb83
		dcd 0xbea9bf04
		dcd 0xbc09e74b
		dcd 0x3e025138
		dcd 0x3ea9dac4
		dcd 0x3f2573f8
		dcd 0xbe367014
		dcd 0xbeb4fca6
		dcd 0x3d9ad700
		dcd 0x3f96884c
		dcd 0xbf129e40
		dcd 0xbf8fe2f5
		dcd 0x3e4a474d
		dcd 0x3f990c95
		dcd 0xbf024236
		dcd 0x3f8799a8
		dcd 0xbeb2ce94
		dcd 0x3f86bc0d
		dcd 0xbe7873c1
		dcd 0xbf4de8b6
		dcd 0xbf926ecb
		dcd 0x3d58dbb0
		dcd 0x3e8e5dfc
		dcd 0x3de35054
		dcd 0xbeeddf8d
		dcd 0x3eec3339
		dcd 0x3f97ea5c
		dcd 0xbe30d2ae
		dcd 0xbfbd0ccd
		dcd 0xbeda1790
		dcd 0xbfe54b2a
		dcd 0x3e543e6c
		dcd 0xbfc2936b
		dcd 0x3f5ff47a
		dcd 0x3a25a288
		dcd 0x3f103416
		dcd 0x3f2e6604
		dcd 0xbf1d4ca1
		dcd 0x3fb3e7bc
		dcd 0xbe8f8208
		dcd 0x3e97d5fb
		dcd 0xbefa5708
		dcd 0x3f8562a3
		dcd 0x3f729a3f
		dcd 0xbf69891c
		dcd 0x3f6b32f0
		dcd 0xbf3a0e2f
		dcd 0x3f810ddc
		dcd 0xbe2c826c
		dcd 0x3f7547a8
		dcd 0xbf8434cc
		dcd 0xbd53af75
		dcd 0x3efd6d09
		dcd 0xc001572c
		dcd 0xbeffd02e
		dcd 0xbe63dfca
		dcd 0xbe3bfe9f
		dcd 0xbfd4500b
		dcd 0x3ea07585
		dcd 0xbf6860b7
		dcd 0x3e2ca376
		dcd 0x3ec38f09
		dcd 0xbd1cd854
		dcd 0x3efa3678
		dcd 0xbea98c17
		dcd 0x3f3ab781
		dcd 0xbe8e8de2
		dcd 0x3e9ac8d7
		dcd 0xbe627da0
		dcd 0xbf77b29e
		dcd 0xbebabcb8
		dcd 0x3f3201ea
		dcd 0xbf80f8d6
		dcd 0xbf7a464a
		dcd 0xbd8b6b8b
		dcd 0xbe8316d8
		dcd 0xbf61f42d
		dcd 0x3ea2f97e
		dcd 0x3f2bdb0a
		dcd 0x4002055d
		dcd 0x3f67b3bf
		dcd 0xbfc2a685
		dcd 0xbf169b5c
		dcd 0x3f44a459
		dcd 0xbfed543c
		dcd 0x3f1d82f1
		dcd 0x3edf8cc0
		dcd 0xbf0dc725
		dcd 0xbf025881
		dcd 0x3f8a59cf
		dcd 0x3eba24de
		dcd 0x3f0956e6
		dcd 0x3e88c03f
		dcd 0xbea89f30
		dcd 0xbf41049c
		dcd 0xbeb40320
		dcd 0xbfbf4914
		dcd 0xbfad9796
		dcd 0x3dfca40c
		dcd 0x3e134e8a
		dcd 0xbd845f2b
		dcd 0xbf3a2675
		dcd 0x3f7f2746
		dcd 0x3e2f7057
		dcd 0x3f875d59
		dcd 0xbf9ddccf
		dcd 0xbf30de8c
		dcd 0x3f114f7c
		dcd 0xbddee788
		dcd 0x3eafeec0
		dcd 0xbf6cf003
		dcd 0xbe950e77
		dcd 0xc01351c6
		dcd 0x3eda778b
		dcd 0x3fd33f1c
		dcd 0xbf362cfd
		dcd 0xbec4d2c6
		dcd 0x3f0c8ffc
		dcd 0xbf8ae919
		dcd 0x3ee08f15
		dcd 0xbf8552e8
		dcd 0x3f66cda6
		dcd 0x3ec397cc
		dcd 0xbe45406e
		dcd 0xbfe4895e
		dcd 0x3dd41960
		dcd 0xbfc11a73
		dcd 0xbf61807a
		dcd 0x4004dc4c
		dcd 0x3fc25774
		dcd 0xbfb7c4d2
		dcd 0x3ff1f683
		dcd 0xbfbb4510
		dcd 0x4010d212
		dcd 0x3f5eb20b
		dcd 0x3fac2d33
		dcd 0xbf77ed07
		dcd 0xbf868b8f
		dcd 0xbf05bfe5
		dcd 0xbfdfe3da
		dcd 0x3fcbe854
		dcd 0xbf9a644b
		dcd 0xbf976ef6
		dcd 0x3fe1a7ef
		dcd 0x3e257821
		dcd 0x3f2873b0
		dcd 0xbf5b7204
		dcd 0xbe31b920
		dcd 0xbf40724d
		dcd 0x3f81401f
		dcd 0x3c87d581
		dcd 0x3f422368
		dcd 0xbfb3b53f
		dcd 0xbdd53603
		dcd 0xbf92bb00
		dcd 0x3dcdeac0
		dcd 0x3fc6219c
		dcd 0xbf38fc2e
		dcd 0xbf4dc3a0
		dcd 0xbe8cac83
		dcd 0xc010a14f
		dcd 0x3f121f86
		dcd 0x3e3749a7
		dcd 0xbfd2e9a8
		dcd 0xbfded189
		dcd 0x3f8fa16e
		dcd 0x3eb10e11
		dcd 0xbec52be9
		dcd 0xbf7d71a0
		dcd 0x4001e89b
		dcd 0xbfa5d016
		dcd 0xbf8a4887
		dcd 0x3fb0ca90
		dcd 0x3c31a130
		dcd 0x3f7ead7f
		dcd 0xbf099ba3
		dcd 0xbfccfac7
		dcd 0xbf7a1e7c
		dcd 0xbfa71967
		dcd 0xbf6f57be
		dcd 0xbf3cc28e
		dcd 0xc0121d1b
		dcd 0xbf8e5e75
		dcd 0xbedd0c9f
		dcd 0x3f76c632
		dcd 0x3f48c8a8
		dcd 0x40352fce
		dcd 0xbd3c7dc1
		dcd 0x3fbcf0b3
		dcd 0x3e86252c
		dcd 0x3de4ee13
		dcd 0xbe55e935
		dcd 0xbf13c7e5
		dcd 0x3f98266c
		dcd 0xbf8bc957
		dcd 0x3f4dad0b
		dcd 0xbf44073c
		dcd 0xbfa66508
		dcd 0xbf5da358
		dcd 0xbeff22d3
		dcd 0xbf6b8837
		dcd 0x3e3469d9
		dcd 0xbf5a6000
		dcd 0x3ce0d410
		dcd 0xbf843f9a
		dcd 0x3fcb5e86
		dcd 0x3f84c10b
		dcd 0x3facf3cd
		dcd 0xbf1c7c80
		dcd 0x3fc0274e
		dcd 0xbc856aef
		dcd 0x3dc1737a
		dcd 0xbf9384b9
		dcd 0x3e8c4b14
		dcd 0xbec63a6d
		dcd 0xc00ab1bf
		dcd 0xbf80be9e
		dcd 0x3ff68b37
		dcd 0xbf3bec70
		dcd 0x3f9fece5
		dcd 0x3f31172d
		dcd 0xbf648bdd
		dcd 0xbf719566
		dcd 0x3f57c256
		dcd 0x3f32194c
		dcd 0xbb21b3fe
		dcd 0x3f4b2092
		dcd 0xbf68c733
		dcd 0xbf3960ac
		dcd 0xbeeffc5b
		dcd 0xbfc622e1
		dcd 0xbdd10733
		dcd 0x3ea3ca84
		dcd 0x3ef670d2
		dcd 0xbf21664e
		dcd 0xbeff0c46
		dcd 0xbf9f613c
		dcd 0xbf2c0c55
		dcd 0x400fefff
		dcd 0x3f4c86db
		dcd 0xbeec08b1
		dcd 0xbf6b0357
		dcd 0xc01c5c96
		dcd 0x3ff905a5
		dcd 0x3f7bbc93
		dcd 0x3f09d26e
		dcd 0x3e7e421b
		dcd 0x3e339733
		dcd 0xbd9e3d1a
		dcd 0x3ea93a6f
		dcd 0xbd62ad2c
		dcd 0x3e3bd933
		dcd 0x3f1305fc
		dcd 0xbcc43775
		dcd 0x3f7164e9
		dcd 0xbf816aa7
		dcd 0x3e95c00f
		dcd 0x3dc2615f
		dcd 0xc00316f2
		dcd 0xbeef8969
		dcd 0xbf3732b6
		dcd 0x3f7de939
		dcd 0xbea02c6d
		dcd 0x4008c8b3
		dcd 0x3f0ac0d8
		dcd 0xbf336aa5
		dcd 0xbeced575
		dcd 0x3fa98489
		dcd 0x3f3ad5e4
		dcd 0x3f4fb83c
		dcd 0xbfc6093b
		dcd 0x3e619fd4
		dcd 0xbd7e16fd
		dcd 0x3f4aa03f
		dcd 0x3f8a86dd
		dcd 0x3ebdb2f3
		dcd 0xbf30aade
		dcd 0xbe1c0df3
		dcd 0x3e82dfa1
		dcd 0xbdd64a43
		dcd 0xbe4f4da5
		dcd 0xbe4e81ed
		dcd 0x3f3ae656
		dcd 0x3fe386fc
		dcd 0x3fadf49a
		dcd 0x3e67cf75
		dcd 0xbf3ec014
		dcd 0x3e58c3eb
		dcd 0xbdf98783
		dcd 0xbf293e01
		dcd 0xc01dd430
		dcd 0x3ed9a889
		dcd 0xbfbe5bb4
		dcd 0xbfddb590
		dcd 0xbf9042a5
		dcd 0xbf6b0912
		dcd 0x3fcb956b
		dcd 0xbecc8c7a
		dcd 0x3e7117c5
		dcd 0x3fbc3ebc
		dcd 0xbf600a06
		dcd 0xbf99b221
		dcd 0xbf838166
		dcd 0x3f5bd4e0
		dcd 0xbf6de7ff
		dcd 0xbeac8f28
		dcd 0x3f2fc694
		dcd 0xbf831270
		dcd 0x3ce0d2b6
		dcd 0xbcee8e09
		dcd 0xbf4863c3
		dcd 0xbf0087a8
		dcd 0xbf070813
		dcd 0x3ac4e358
		dcd 0xbf13b900
		dcd 0x3ed359a0
		dcd 0x3f19b8fb
		dcd 0x3f9d43a1
		dcd 0x3e956738
		dcd 0x3e5ddb0d
		dcd 0xbf5ca61f
		dcd 0xbe416589
		dcd 0x3f183347
		dcd 0xbfb94687
		dcd 0x3f245af8
		dcd 0xbfbc496d
		dcd 0xbd3f83a2
		dcd 0xbf5632f5
		dcd 0x3d09df83
		dcd 0xbd742307
		dcd 0x3e76524b
		dcd 0x3edbdd40
		dcd 0x3f8e450b
		dcd 0xbec4afb9
		dcd 0xbeddb683
		dcd 0xbec5e148
		dcd 0xbf2e4de5
		dcd 0xbf9843da
		dcd 0x3fbae1da
		dcd 0xbe49eed2
		dcd 0xbeda514d
		dcd 0xbfa9b510
		dcd 0xbd434efb
		dcd 0x3ffab34c
		dcd 0x3eacba95
		dcd 0xbf1510d1
		dcd 0xbf5324ee
		dcd 0xbea2793b
		dcd 0xbe0df271
		dcd 0xbf2f6266
		dcd 0x3f014c63
		dcd 0xbf31a536
		dcd 0xbe4ba6bd
		dcd 0xbfde2eed
		dcd 0x3f63dd1b
		dcd 0x3f866acc
		dcd 0x3fbc92bf
		dcd 0xbfb039ba
		dcd 0xbf77f3c9
		dcd 0xbf9de3d5
		dcd 0x3e0aa91e
		dcd 0xbf27c1be
		dcd 0x3e80579e
		dcd 0xbe8c4ac7
		dcd 0x3fa7dc7f
		dcd 0x3fb68af3
		dcd 0x3eac15f7
		dcd 0xc03837d1
		dcd 0x3fe63ceb
		dcd 0xbfa1a33f
		dcd 0xbff288e5
		dcd 0xc0282277
		dcd 0x3f537f2c
		dcd 0x3f0a4b34
		dcd 0x3f5f1207
		dcd 0xbd4f326a
		dcd 0xc0231b65
		dcd 0x3f8aaab6
		dcd 0x3fdb3de0
		dcd 0x3efee63c
		dcd 0x3f9a918b
		dcd 0xbf9a7bb5
		dcd 0xbff644bb
		dcd 0x3f0d4427
		dcd 0x3d79af6d
		dcd 0x3f087abc
		dcd 0x3fa0e9cb
		dcd 0x3ef9c98b
		dcd 0xbf274e7d
		dcd 0xbf03c547
		dcd 0x3e6abe41
		dcd 0x3e266590
		dcd 0x3ec7b5cf
		dcd 0xbf40b07d
		dcd 0xbd9acbee
		dcd 0x3e290ac4
		dcd 0x3fb56ac9
		dcd 0xbf2478a6
		dcd 0xbfc9bd6f
		dcd 0xc016ed37
		dcd 0xbf0f956e
		dcd 0xbec7bb88
		dcd 0xbebd4c05
		dcd 0x3e40600d
		dcd 0xbf1c0fe4
		dcd 0x3e8051cc
		dcd 0xbfac6798
		dcd 0xbfcfa1ee
		dcd 0x3ed088d4
		dcd 0xbe0a4783
		dcd 0xbfb13e57
		dcd 0xbfc23782
		dcd 0x3e497980
		dcd 0x3f15b209
		dcd 0xbf016611
		dcd 0x3f821244
		dcd 0xbf2ff79a
		dcd 0x3f5ea433
		dcd 0x3f87f0c2
		dcd 0x3ed97cb7
		dcd 0x3fb3a5a5
		dcd 0x3fa6e41a
		dcd 0x3f89eb9d
		dcd 0x3eb40810
		dcd 0x3ee218fc
		dcd 0x3dfa2954
		dcd 0xbebabd1a
		dcd 0xbeaed622
		dcd 0x3f45b60d
		dcd 0x3cb06b5f
		dcd 0xbf3c1e42
		dcd 0xbfd42165
		dcd 0x3e0b385b
		dcd 0xbeb83661
		dcd 0x3f1e1a38
		dcd 0xbf70c19b
		dcd 0xbfb35b9e
		dcd 0x3f137eba
		dcd 0xbff16a3e
		dcd 0x3ef2d8e9
		dcd 0x3f7b39db
		dcd 0x3ffdc1dc
		dcd 0xbf54ca86
		dcd 0x3efa492f
		dcd 0xbfb52a09
		dcd 0xbfb876c3
		dcd 0xbf53c6ea
		dcd 0xbf03887b
		dcd 0xbec6d8d4
		dcd 0x3eb84f50
		dcd 0xbf419931
		dcd 0x3e7b903b
		dcd 0x3edc6753
		dcd 0xbf886ce8
		dcd 0x3f5f6d86
		dcd 0x3f499760
		dcd 0xbfa34cec
		dcd 0x3f97385d
		dcd 0xbf88a8a5
		dcd 0x3ebb8c9b
		dcd 0x3fd910ab
		dcd 0x3fcb485b
		dcd 0x3f387516
		dcd 0x3f0d72c8
		dcd 0x3ea159bd
		dcd 0x3e031683
		dcd 0xbf83812c
		dcd 0x3ec96eeb
		dcd 0xbeddc900
		dcd 0xbffc44f2
		dcd 0x3facd3a1
		dcd 0x3f53ca6d
		dcd 0x3f93eb6e
		dcd 0x3e2d142c
		dcd 0x3fa116e8
		dcd 0x3f1c5608
		dcd 0x3e6e0c89
		dcd 0x3e2ba22b
		dcd 0x3f1d0b82
		dcd 0x3d498f15
		dcd 0x3e7bfe9c
		dcd 0x3f2cf054
		dcd 0x3fa91242
		dcd 0xbefc3ad8
		dcd 0xbf5de1ba
		dcd 0xbd99f6d6
		dcd 0x3f952f6c
		dcd 0x3e7ee7bc
		dcd 0xbf0f7dfb
		dcd 0x3fa80d08
		dcd 0x3f4fd2fc
		dcd 0x3e9f5004
		dcd 0xbea8cc50
		dcd 0xbf036c1a
		dcd 0xbf750c9d
		dcd 0x3e52819a
		dcd 0x3fba98db
		dcd 0x3e5a9ee7
		dcd 0xbefaa767
		dcd 0xbfaf345f
		dcd 0xbf0a4d0e
		dcd 0x3e92dec2
		dcd 0x3ef2267a
		dcd 0xbf632f08
		dcd 0xbfb3ac23
		dcd 0x3f32c5ff
		dcd 0xbf188fe7
		dcd 0xbf86949f
		dcd 0xbe9530de
		dcd 0x3f9bc7d9
		dcd 0x3ed49d1b
		dcd 0x3e318b36
		dcd 0xbda20d8e
		dcd 0xbeda1c5d
		dcd 0xbf341e70
		dcd 0x3fc5ccbf
		dcd 0xbd7aeaa9
		dcd 0xbf7f9fd3
		dcd 0x3f06d508
		dcd 0xc007d191
		dcd 0x3e0ef162
		dcd 0xbfaec801
		dcd 0xbf36791b
		dcd 0xbefbbcb3
		dcd 0x3e08222c
		dcd 0x3ee3c9d7
		dcd 0xbfe2433e
		dcd 0x3f1d4a2f
		dcd 0xbf7223df
		dcd 0x3ed350bb
		dcd 0x3e282f83
		dcd 0x3f3a14c1
		dcd 0x3fa947d3
		dcd 0x3f6312ad
		dcd 0xbcbc0c58
		dcd 0x3f5c4588
		dcd 0x3dd4ecf2
		dcd 0xbf8a591d
		dcd 0x3ec3ca09
		dcd 0x3f552979
		dcd 0x3f90c530
		dcd 0xbf3ae3ae
		dcd 0x3f2499b5
		dcd 0xbf5c3b16
		dcd 0xbf244a25
		dcd 0x3f6091f4
		dcd 0xbf74066a
		dcd 0xbddf0436
		dcd 0xbfd3d86d
		dcd 0xbe666307
		dcd 0xbf106df6
		dcd 0xbf9ac7aa
		dcd 0xbf4d457c
		dcd 0xbf9b6bf6
		dcd 0x3ecc640c
		dcd 0xbf1a9380
		dcd 0xbfaa6f20
		dcd 0x3eb8eb09
		dcd 0x3f73e3e7
		dcd 0x4033455b
		dcd 0xbd4404bd
		dcd 0xbed2d321
		dcd 0x3f12ced2
		dcd 0xbe948450
		dcd 0xbf36e940
		dcd 0x3f3beb19
		dcd 0x40029935
		dcd 0x3fbd5dfd
		dcd 0x3eb9df11
		dcd 0xbf706900
		dcd 0xbc9e6ba6
		dcd 0x3ea58e2f
		dcd 0x3eb470e5
		dcd 0x3f47d58b
		dcd 0x400b1696
		dcd 0xbf8c9cf2
		dcd 0x3e8d4f13
		dcd 0x3f844c7b
		dcd 0x3f79e164
		dcd 0x403542be
		dcd 0xbf17f168
		dcd 0xbd10a375
		dcd 0x3fae5b55
		dcd 0xbf94c0f3
		dcd 0xbf11c672
		dcd 0xc00b3db6
		dcd 0x3d7b8047
		dcd 0xbf615da8
		dcd 0xbf52f751
		dcd 0xbf391b18
		dcd 0xbe25156a
		dcd 0x3e27f2f1
MYEPS	dcd 0x358637bd

SV		space 120
	end


;|  0.43802 |  0.78255 |  0.04498 | -0.58410 | -0.52449 |  1.44379 |  0.97407 | -1.04379 | -0.26865 |  0.53176 | -0.60843 |  0.02228 | -1.38240 |  2.63689 |  0.21246 |  0.28874 | -1.52012 | -1.00759 | -2.30187 | -1.40397 | -0.57727 |  0.31990 | -0.06203 | -0.52747 | -0.19888 |  0.39006 |  0.13596 |  1.15562 | -0.07913 | -0.80184 |
;| -0.42340 | -0.13859 | -0.47422 |  0.70272 | -0.59868 | -1.83646 | -1.20512 | -1.25748 | -1.44007 | -1.07213 |  1.74688 |  0.33333 | -1.50152 | -0.02983 |  0.90393 | -1.14973 |  0.87482 | -0.97764 |  0.42669 | -0.10411 |  1.18867 |  0.48133 |  0.79151 |  0.00150 | -1.73581 | -0.75269 | -0.35979 |  0.16902 | -0.42600 | -1.21423 |
;| -0.27527 | -1.08702 |  0.55088 | -0.84893 |  0.72586 | -0.61881 |  0.68625 | -0.89697 | -0.20508 | -1.99988 |  0.70328 |  1.31943 |  1.50122 | -0.41777 | -0.92730 | -0.01512 |  0.00063 | -0.06808 |  1.65036 | -1.14633 | -1.09208 | -0.63047 |  1.08224 | -0.57704 |  0.89009 | -0.07558 |  0.61759 |  1.25851 | -0.70359 |  0.39920 |
;|  0.36751 | -0.26376 | -0.14719 | -0.76010 | -0.51926 |  0.27318 |  0.47796 |  0.37191 |  1.82562 |  0.89150 | -2.09543 |  0.71791 |  0.37641 | -2.12768 | -0.43210 | -0.36875 |  0.56329 | -0.25603 | -0.71162 |  0.10055 |  0.80342 | -0.49814 |  0.37051 |  0.41279 |  1.05013 |  0.16508 | -0.94045 |  0.61069 |  1.54531 | -0.60381 |
;|  0.04623 | -0.39095 | -0.15052 | -0.04893 |  0.13445 | -0.84141 | -0.87536 |  1.06652 | -0.96027 | -0.49617 |  0.33354 | -1.23340 | -1.60245 | -0.74734 |  0.02869 |  0.70681 |  0.68124 | -0.88263 | -0.38442 |  1.54790 | -0.76574 | -1.24515 | -0.69011 |  0.60048 |  1.47323 |  1.41732 | -1.40123 |  0.23247 | -0.06126 | -1.33152 |
;| -0.00676 | -0.36903 |  1.29790 |  0.07399 | -0.16442 | -0.37630 | -0.19839 | -0.08606 |  0.79854 | -0.99104 |  2.61884 |  0.82691 | -0.73356 | -0.71948 | -0.22037 |  0.86385 | -0.61445 |  0.31831 |  0.54907 | -0.72260 | -1.29996 | -0.67206 | -0.15240 |  1.22863 | -1.37676 | -0.64247 |  0.57615 |  0.16761 | -0.99853 |  0.36117 |
;|  0.99462 |  0.29992 | -0.70298 |  0.11844 | -0.32782 |  0.12550 | -0.18511 | -2.73821 | -0.28160 |  0.42012 | -0.65118 | -0.15991 | -1.41797 | -0.48548 |  0.16579 | -0.62246 |  1.40551 |  0.67131 | -1.08524 | -0.80377 | -0.86577 |  2.24902 |  0.25561 |  0.29180 | -0.96856 | -1.57609 | -1.88605 |  0.61346 |  0.52669 |  0.95270 |
;|  0.87563 |  0.72620 | -0.52688 | -0.46821 |  0.12850 |  0.14323 | -2.09451 |  0.80354 |  1.33092 |  1.37850 |  1.80987 |  0.77839 | -0.67109 | -1.81161 |  0.64101 | -1.36698 | -0.28029 |  2.03158 |  0.43859 | -0.27475 | -0.49831 |  0.79893 | -0.10463 |  0.21666 | -1.23352 | -2.35823 |  0.47431 |  0.04921 | -2.12217 |  2.80111 |
;|  1.46474 |  0.77110 | -0.36283 | -0.91946 |  0.59581 |  0.02240 | -0.07100 |  0.63478 | -0.83397 |  0.35407 | -0.38025 |  1.21558 | -1.50361 | -0.56279 | -0.02778 |  0.27108 |  0.29655 |  0.90509 | -1.04159 | -2.25985 | -0.92005 | -0.46100 | -0.20244 | -0.86191 |  0.13541 | -0.56087 |  0.98135 |  0.24609 |  0.13959 | -0.04786 |
;| -1.69952 |  1.57078 | -1.77376 |  0.72560 |  1.14289 |  0.98394 | -1.85423 |  1.30475 |  0.36153 |  0.68136 |  2.12264 |  0.28909 | -0.57533 |  1.47130 |  0.47114 | -0.33154 | -0.48895 | -1.52071 |  0.90158 |  0.57079 |  0.17619 | -0.91802 | -0.20167 | -0.18886 | -0.65530 | -0.39010 |  1.98248 |  0.67554 | -1.36548 | -0.41177 |
;| -1.33866 | -1.08404 | -1.31603 | -0.66066 |  0.48716 |  0.04466 | -0.60302 |  0.51149 |  0.04816 | -1.15877 | -0.35970 | -1.37012 |  1.33171 | -0.30946 |  0.63116 | -0.00842 |  1.04207 | -0.58831 |  0.38202 |  0.17899 | -0.85303 | -2.44315 |  0.73008 |  0.59453 |  0.25067 | -0.36972 | -0.83122 |  1.32087 | -0.71279 |  0.57347 |
;|  0.14043 |  0.57464 | -0.74478 |  0.44991 | -1.48031 | -0.58352 | -0.55593 |  1.12377 | -0.58099 |  0.70866 | -0.48941 | -0.39538 |  1.30187 | -1.58032 | -0.40873 |  0.12726 |  0.94767 |  0.76813 | -0.19263 | -1.64776 |  0.02744 |  1.94548 |  1.77756 | -1.44746 | -0.27401 |  0.18787 |  0.48884 | -0.49264 | -0.49167 | -0.29007 |
;| -0.23339 | -0.02917 | -0.54163 | -1.16690 | -0.52321 |  0.74370 | -0.40091 | -1.15723 |  0.94122 |  0.48198 |  0.47336 | -0.68033 |  0.08150 |  0.86822 | -1.98570 |  0.33175 | -0.91225 | -1.85413 | -1.78544 | -1.74077 | -1.03319 |  0.98335 |  1.35903 |  0.64201 |  1.31142 | -0.60962 | -1.41535 | -0.86673 |  0.13294 | -0.71450 |
;| -1.23229 |  1.30360 | -2.01395 |  0.80324 | -1.15635 |  1.88423 | -1.93193 | -0.99004 |  1.73214 | -0.90239 |  1.39934 | -0.53681 | -0.11703 | -1.12751 | -0.66093 |  0.64630 |  0.91875 |  0.61528 |  0.10356 |  1.12211 |  1.58882 |  0.53837 |  0.22638 | -1.47099 |  1.42612 |  0.25062 | -1.44112 | -0.07518 |  0.44490 |  0.73406 |
;| -0.23538 |  0.92711 | -0.26842 | -0.57977 | -0.71726 | -0.01144 |  0.06508 |  0.81966 |  0.03914 | -0.93803 | -2.25398 | -1.33476 |  0.08981 |  0.14074 | -0.25591 | -0.17816 | -0.72678 |  0.43662 | -1.50862 |  0.34581 |  1.03714 |  0.24830 | -0.74512 | -0.04676 |  0.33611 | -1.34691 | -0.82725 |  1.16551 | -1.76768 |  2.04060 |
;| -2.07329 | -2.17405 |  1.42387 | -1.69613 |  1.33333 | -0.94961 | -1.63884 |  1.44463 | -0.63225 |  0.52834 |  0.80403 |  1.41077 |  0.15853 | -0.75581 |  0.66869 | -0.35349 |  1.00824 | -0.55382 | -0.88087 | -0.38510 |  1.35119 |  0.17538 |  0.21168 | -0.83672 | -2.87841 | -1.62213 | -0.51380 |  0.24893 |  0.61441 |  1.47943 |
;| -1.51964 | -0.85171 | -0.74690 | -1.33314 |  1.19266 |  1.91064 | -0.19591 | -0.45641 | -1.08778 |  0.34464 |  0.80442 |  3.73987 |  1.45219 |  0.00179 |  2.19765 |  0.07561 | -0.16847 | -0.50916 |  2.07595 | -0.99002 | -0.61127 | -0.07726 | -0.12184 |  0.03366 |  1.79873 |  0.40729 | -0.38837 | -0.56052 | -0.94586 |  0.36303 |
;|  1.21646 |  0.70297 |  0.44689 |  0.26441 |  0.42856 |  1.77723 |  0.24856 | -0.83103 |  0.69391 |  2.37969 | -0.32024 |  0.87811 |  0.21129 |  0.93423 | -0.12224 |  1.17603 |  0.95812 |  1.08087 |  1.51829 |  2.02982 |  1.50120 |  0.33052 | -0.66110 | -0.05960 | -1.26279 | -0.13504 |  0.35998 |  1.31290 |  0.41273 | -0.93910 |
;|  1.57680 |  0.41152 |  0.13323 |  0.86134 |  0.91265 | -0.18266 | -0.00322 | -1.66270 |  0.21083 |  0.99834 |  0.05670 |  0.47073 | -0.78449 |  0.97666 | -0.74876 | -0.57273 | -1.03286 |  0.36356 | -1.43569 | -1.29541 | -0.01629 | -0.05534 | -2.46608 |  0.24055 | -1.89480 | -1.38471 | -0.75624 |  0.81181 |  0.16424 | -0.01934 |
;|  0.32188 |  0.47963 |  1.17019 | -0.74899 |  2.03869 | -0.48907 | -0.76655 |  1.18213 |  1.77538 | -2.07294 |  1.71146 | -0.07449 |  0.15584 | -0.24811 |  0.84118 | -1.12411 | -0.05168 |  0.53648 |  1.89034 | -1.08034 |  0.09446 |  0.18345 |  0.42511 |  0.42942 | -2.62710 | -1.51732 |  0.24567 |  0.31116 |  0.72688 |  0.32335 |
;| -0.09819 | -1.50148 |  0.45002 | -0.65797 | -1.20070 | -0.87775 |  1.52080 | -0.69713 |  1.12884 |  0.35099 |  0.79054 | -0.50747 | -1.39986 |  0.65432 |  0.05063 |  0.19754 |  0.49497 |  0.26709 | -1.46305 |  1.38118 | -1.15249 |  0.57431 | -1.48717 |  1.11148 |  0.82616 |  0.19675 |  0.43048 | -0.32968 |  1.32250 |  0.35242 |
;| -0.03868 |  0.15233 | -0.36185 | -1.80351 |  0.57990 |  0.49834 |  2.16881 | -0.03045 |  0.94408 | -0.07559 |  0.60693 |  1.45124 | -0.54487 | -0.35573 |  0.27907 |  1.19570 | -2.02095 | -0.32934 |  2.26282 |  0.01084 |  0.27401 | -0.02395 | -1.73210 | -0.38415 |  0.54021 |  0.58475 | -1.06582 | -0.51337 |  0.88700 |  0.78060 |
;| -1.66013 | -1.55334 | -0.35522 | -0.00958 | -1.37594 | -1.79732 | -0.19159 |  0.78467 | -1.57133 | -1.15269 |  0.17033 |  0.18880 | -0.60288 |  0.28715 |  1.52060 | -0.50882 | -0.49964 | -0.75398 |  0.86990 |  0.99483 | -0.38716 |  0.94295 | -1.12703 | -0.43303 |  0.87137 | -0.50546 |  0.87276 | -0.95722 | -0.02296 |  2.17325 |
;|  0.85851 |  1.45094 |  0.18853 | -0.45078 | -1.28382 |  0.78896 |  1.20488 | -1.29719 | -1.13379 |  1.10995 |  0.13178 |  0.39690 |  0.95708 | -0.44323 |  0.84118 |  1.05938 | -0.22253 | -0.35159 |  1.34513 | -0.53753 | -2.16710 | -1.01107 | -0.91811 | -0.38648 | -0.05059 |  1.01618 |  0.78747 |  0.20557 |  0.86044 | -1.09854 |
;|  1.53181 |  2.07019 | -0.96722 |  1.67004 | -0.27993 | -0.59548 | -1.15650 | -1.58920 |  1.76895 |  0.36647 | -0.21885 |  0.72038 | -0.21876 |  0.71345 | -1.06096 | -0.34923 | -0.18359 | -1.49442 | -0.96846 | -1.60140 | -1.00582 |  0.29248 |  1.59050 | -0.68088 | -2.54855 | -0.68737 | -1.27578 |  1.45779 |  0.10397 |  0.27599 |
;| -1.08967 | -1.43645 | -0.10455 |  0.33628 | -0.84443 | -1.11402 | -0.01031 |  0.58884 |  0.38826 |  0.96126 | -0.10944 |  0.12292 | -0.37253 |  0.57953 | -0.31218 |  1.05261 | -1.65869 | -1.35619 | -1.05113 | -0.97703 |  1.92612 |  0.09491 | -0.39951 | -1.18957 |  1.08333 |  0.86969 |  1.18141 |  0.21350 | -1.08084 |  1.03358 |
;| -0.74995 |  0.17377 | -1.42149 | -1.17258 | -0.55798 | -0.09790 |  0.03604 | -0.16490 | -1.98129 |  1.10583 |  0.03240 | -0.21581 |  0.66043 |  1.95477 |  0.58275 | -0.24263 |  0.31340 |  0.12336 | -0.52246 | -1.30546 | -0.73408 | -2.04828 |  0.23544 |  1.46002 |  1.71283 |  1.06203 | -1.06765 | -0.48956 |  0.38240 |  0.97610 |
;| -0.35720 | -0.03140 |  0.76111 |  1.13544 |  0.63186 |  0.74015 | -0.61547 | -1.13224 | -0.68759 | -1.46375 |  0.36001 | -0.41350 | -1.29173 | -0.60750 | -0.08019 | -0.80433 | -0.90773 |  0.14385 | -1.74914 | -0.93493 |  1.24942 | -0.46785 |  1.47066 | -0.19720 |  0.49785 |  0.42478 |  0.36631 | -1.36879 |  0.83266 |  2.83220 |
;| -0.70935 | -0.63675 |  0.33739 | -0.16395 |  0.95616 |  0.81445 | -1.49342 | -1.07657 | -0.77864 |  1.13374 | -0.30983 | -0.46605 |  1.32815 | -1.21545 | -1.15390 | -1.14401 |  0.16859 | -0.06463 |  1.59303 | -0.73734 |  0.69176 | -0.71562 | -0.87515 | -0.42640 |  1.20757 |  1.40349 |  1.69582 | -0.54024 |  1.13102 | -0.59353 |
;| -1.55915 |  0.36797 | -0.91570 |  0.30870 |  0.93501 |  0.07479 |  1.01061 | -0.62437 |  0.12070 | -1.13769 | -0.00033 | -0.66608 | -1.57131 | -0.12393 |  0.45846 |  0.05294 |  0.38195 | -0.72715 | -1.20619 | -2.28303 | -0.89276 |  0.99184 | -1.20075 | -1.32584 | -1.20690 |  1.30384 |  1.58815 |  0.28686 | -0.73004 | -0.03531 |
;|  1.47870 | -0.09659 | -1.42705 | -0.11273 | -0.18571 | -0.34772 | -0.95429 | -0.08504 | -0.31989 | -0.47023 |  0.48609 |  0.22685 |  0.00238 | -0.18520 | -0.38348 |  0.27806 | -0.03829 |  0.99669 | -1.18307 | -1.11226 | -0.94369 | -0.31284 | -1.02739 | -0.04768 | -1.92397 |  1.07750 |  0.72054 |  0.47295 |  0.64297 |  1.36216 |
;|  0.46806 | -0.35090 |  1.45955 | -1.85801 |  1.26090 | -0.74685 | -0.77692 |  1.08383 |  0.54318 | -1.46253 | -1.23377 | -0.83356 | -0.01365 | -0.30822 | -0.03626 |  0.11099 |  0.48870 |  0.17133 |  1.76294 | -0.43174 |  0.84281 |  2.13725 |  0.85872 |  1.95860 |  0.55182 |  0.35162 |  0.55253 | -0.88744 | -0.86028 | -1.16214 |
;| -1.23029 |  0.97570 | -1.37488 | -0.47133 | -0.28055 |  0.24126 | -0.29156 |  1.38070 |  0.79117 | -0.11646 | -1.94149 | -0.24972 | -0.87560 |  1.18148 |  1.50803 | -0.46460 | -0.33115 |  1.05754 |  0.16159 |  0.96396 |  0.69570 |  0.54201 | -0.92932 |  0.33736 |  0.06096 |  0.44160 |  0.31514 | -1.40369 | -0.64176 | -0.56943 |
;| -0.45127 |  1.90170 | -0.54306 | -0.39127 | -0.17688 | -1.49821 |  0.25007 |  0.47672 | -0.46686 |  0.21025 |  0.88899 | -0.21003 |  1.45076 | -0.15044 |  0.24860 |  0.46133 |  0.72936 | -1.23330 |  0.65802 |  0.78431 | -0.00247 | -0.70085 | -0.33703 | -0.58229 |  0.53312 |  0.12215 |  0.12802 |  0.69833 |  0.87723 | -2.17564 |
;|  0.52638 |  0.59987 | -0.29694 |  0.50783 |  0.41268 | -1.27288 | -0.89251 |  0.33731 |  1.71220 | -0.22022 | -0.47493 | -2.13952 |  0.71163 |  0.77743 | -1.33653 |  1.18684 | -0.27843 | -0.69090 | -0.85721 |  2.83104 |  0.79347 | -0.40397 |  0.68662 | -0.82478 |  1.25713 | -0.36472 | -1.02738 | -0.59595 | -0.95322 |  0.06140 |
;|  1.00270 | -0.14069 | -0.18869 |  0.76510 |  1.74631 |  1.33983 | -0.37630 | -0.30393 |  0.01743 |  0.09706 |  1.22817 |  1.34150 |  0.05732 | -0.36404 |  1.00454 | -0.17268 |  0.30231 |  0.56762 | -0.17356 | -0.04602 | -0.90929 |  1.32436 | -1.02400 | -0.31733 |  0.48787 | -0.34148 |  0.39342 | -1.05141 | -0.10889 | -0.88034 |
;|  0.93541 | -0.46110 |  0.26617 | -0.44947 |  0.91653 | -0.62270 | -0.29415 | -0.34592 | -0.46218 | -0.61230 | -1.22446 |  0.84932 | -0.73957 | -0.87849 |  0.65810 | -1.47695 | -0.22118 | -0.10884 | -0.75174 |  1.47610 | -0.72413 |  0.72983 |  0.02744 | -0.13862 | -0.65354 |  0.77231 | -0.43317 | -0.29139 | -1.65504 | -0.82409 |
;| -1.47840 |  0.99392 |  2.04944 |  1.66120 | -1.76353 |  1.47572 | -0.45501 | -1.08784 | -3.40529 |  0.15702 |  1.15197 | -0.82681 | -0.13904 |  1.10321 |  0.51626 | -0.42596 | -0.96757 |  0.34362 |  1.00977 |  0.26200 | -0.46872 |  0.81140 | -0.02912 | -0.68510 | -0.51473 |  0.02154 | -1.97085 |  1.21704 | -0.22499 | -0.72307 |
;| -0.04734 |  0.16505 |  0.82955 |  0.63552 |  0.94609 | -0.19010 | -0.18806 | -2.37200 |  0.13484 |  1.52568 | -1.55735 | -0.17759 |  0.92234 |  0.32896 | -1.22454 | -1.79136 | -0.36472 | -0.92554 |  0.01658 |  0.11178 | -1.54794 | -1.54716 | -0.78277 |  0.50507 |  0.22924 | -0.73484 |  1.35021 |  0.41526 | -0.56418 | -0.16121 |
;| -0.21274 | -1.72986 | -0.94736 | -0.72441 | -1.30580 |  0.20895 | -0.72974 | -0.48265 |  0.14448 |  0.29243 | -0.84453 |  0.63872 | -1.94795 | -0.04225 |  0.09185 |  0.20727 |  0.69534 | -0.29113 |  0.75835 | -0.20890 | -0.10206 |  0.22034 | -0.50207 | -0.69393 |  0.16250 | -1.65727 |  0.82731 |  0.17338 | -1.20922 |  0.16401 |


;|  11.253353 |  10.892931 |  10.061097 |  9.085666 |  8.608721 |  8.051885 |  7.941871 |  7.621772 |  7.004272 |  6.926343 |  6.616699 |  6.464980 |  6.290920 |  6.150542 |  5.837662 |  5.364999 |  4.856955 |  4.559248 |  4.216529 |  4.113425 |  3.813951 |  3.424587 |  2.981724 |  2.765702 |  2.596538 |  2.358337 |  2.147299 |  2.008966 |  1.803101 |  0.789787 |
