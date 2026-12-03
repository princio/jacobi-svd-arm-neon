function A=editFilesForSingleAssemblerFile(M=100, N=75, my_eps=0.000001)
clc
more off

ws_path = '../benchmarks/';

A=randn(M, N);
 
printf("\nInizio calcolo autovalori...");
s = svd(A);
printf("Fatto.\n");
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
printf("Inizio caricamento matrice ed epsilon in jacobi0.s...");


file_name_new = strcat(ws_path, 'Trace32-', num2str(M), 'x', num2str(N), '/jacobi64.s');
file_name_old = strcat(ws_path, 'Trace32-', num2str(M), 'x', num2str(N), '/jacobi64.s.bak');

file_name_new
file_name_old

rename(file_name_new, file_name_old);      
fidR = fopen(file_name_old, 'r');
fidW = fopen(file_name_new, 'w+');

while ((ch = fgets(fidR)) != -1)
  if(regexp(ch, "M\t\t\tequ \d*"))
    fprintf(fidW, "M\t\t\tequ %d\n", M);
  elseif(regexp(ch, "N\t\t\tequ \d*"))
    fprintf(fidW, "N\t\t\tequ %d\n", N);
  elseif(strcmp(ch, ";$\n"))
    fputs(fidW, ch);
    break;
  elseif
    fputs(fidW, ch);
  endif
endwhile

fprintf(fidW, "B");
for(j=1:N)
  for(i=1:M)
    fprintf(fidW, "\t\tdcd 0x%s\n", num2hex(single(A(i, j))));
  endfor
endfor
my_eps
fprintf(fidW, "MYEPS\tdcd 0x%s\n", num2hex(single(my_eps)));
fprintf(fidW, "\nSV\t\tspace %d\n\tend", N*4);
fprintf(fidW, "\n\n\n");
for(i=1:M)
  fprintf(fidW, ";");
  for(j=1:N)
    if(single(A(i, j)) >= 0)
      fprintf(fidW, "|  %2.5f ", single(A(i, j)));
    else
      fprintf(fidW, "| %2.5f ", single(A(i, j)));
      endif
  endfor
    fprintf(fidW, "|\n");
endfor
fprintf(fidW, "\n\n;");
for(j=1:N)
    fprintf(fidW, "|  %2.6f ", s(j));
endfor
fprintf(fidW, "|\n");



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
printf("Salvo la matrice in Jacobi.m...");
file_m = strcat(ws_path, 'Trace32-', num2str(M), 'x', num2str(N), '/jacobi.m');
save file_m A;
printf("Fatto.\n");
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


fclose(fidW);
fclose(fidR);
printf("Fatto.\n");
printf("Stampo i valori singolari trovati attraverso la funzione \"svd\" di octave:\n");
for(j=1:5:N-5)
  printf("   %2.6f", s(j:j+5));
  printf("\n");
endfor
printf("   %2.6f", s(j+5:N));
printf("\n");
endfunction