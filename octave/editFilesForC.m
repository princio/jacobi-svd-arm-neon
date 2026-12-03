function A=editFilesForC(A=0, M=8, N=6, my_eps=0.000001)
clc
more off
if(A==0)
  A=randn(M, N);
else
  M=size(A, 1);
  N=size(A, 2);
endif
printf("\nInizio calcolo autovalori...");
s = svd(A);
printf("Fatto.\n");
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
printf("Inizio scrittura Jacobi.h...");
fid = fopen( '../src/jacobi.h', 'w' );
fprintf(fid, "#ifndef JACOBI_H_\n");
fprintf(fid, "#define JACOBI_H_\n\n");
fprintf(fid, "#define M %i\n", M);
fprintf(fid, "#define N %i\n\n" , N);
fprintf(fid, "float eps = %f;\n\n", my_eps);
fprintf(fid, "float mtxA[M][N] = {\n");
for i=1:M
  fprintf(fid, "  {");
  for j=1:N-1
    fprintf(fid, "   %+1.7f,", A(i, j));
  endfor
  fprintf(fid, "  %+1.7f\t},\n", A(i, N));
endfor
fprintf(fid, "  };\n");

fprintf(fid, "float mtxB[N*M] = {\n");
quoziente=5*(floor(M/5)-1);
for j=1:N
    fprintf(fid, "   %+1.7f,", A(:, j));
    fprintf(fid, "\n");
endfor
fprintf(fid, "  };\n");

fprintf(fid, "\nfloat single_values[N] = { ");
fprintf(fid, "%1.7f, ", s(1:N-1));
fprintf(fid, "%1.7f };\n\n", s(N));


fprintf(fid, "float SV[N] ={ ");
fprintf(fid, "%1.1f, ", zeros(1,N));
fprintf(fid, "};");

fprintf(fid, "\nextern int jacobiSVD64(float * matrix_ptr, float * sv_ptr, float * eps);\n");

fwrite(fid, "\n\n#endif /* JACOBI_H_ */\n");
fclose(fid);
printf("Fatto.\n");
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
rename("../src/jacobi64.s",
    "../src/jacobi64.s.bak");
fidOld = fopen("../src/jacobi64.s.bak", "r");
fidNew = fopen( '../src/jacobi64.s', 'w+' );


while ((ch = fgets(fidOld)) != -1)
  if(regexp(ch, "M\t\t\tequ \d*"))
    fprintf(fidNew, "M\t\t\tequ %d\n", M);
  elseif(regexp(ch, "N\t\t\tequ \d*"))
    fprintf(fidNew, "N\t\t\tequ %d\n", N);
  else
    fputs(fidNew, ch);
  endif
endwhile
fclose(fidOld);
fclose(fidNew);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
printf("Salvo la matrice in Jacobi.m...");
save "../src/jacobi.m" A;
printf("Fatto.\n");
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
printf("Stampo i valori singolari trovati attraverso la funzione \"svd\" di octave:\n");
for(j=1:5:N-5)
  printf("   %2.6f", s(j:j+5));
  printf("\n");
endfor
printf("   %2.6f", s(j+5:N));
printf("\n");
endfunction