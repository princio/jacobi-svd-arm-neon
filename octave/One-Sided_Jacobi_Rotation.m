function A=algorithm(myeps=0.0001)

load("../src/jacobi.m")

clc
more off

M=size(A, 1);
N=size(A, 2);

singvals=zeros(N, 1);

tao=0;
U=A;
conv_count=100;
alpha=beta=gamma=0;

printf("\n\nOriginal A\n", i-1, j-1);
A
exit_flag=false;
do
  exit_flag=true;
  printf("\n\n----------------------------------   %d   ----------------------------------", conv_count);
  for j=N:-1:2
    for i=j-1:-1:1
    alpha=beta=gamma=0;
      for k=M:-1:1
        alpha += U(k, i) * U(k, i);
        beta += U(k, j) * U(k, j);
        gamma += U(k, i) * U(k, j);
      endfor
      
      limit=abs(gamma)/sqrt(alpha*beta);
      
      if(limit > myeps)
        exit_flag=false;
      endif
      
      tao = (beta - alpha) / (2 * gamma);
      t = sign(tao) / (abs(tao) + sqrt(1 + tao^2));
      c = 1 / ( sqrt(1 + t^2) );
      s=c*t;
        
      printf("\n____________________________________________________________________________________");
      printf("\n[alpha:%f, beta:%f, gamma:%f, tao:%f, limit:%f]\t\t|(i,j):(%d,%d)", alpha, beta, gamma, tao, limit, i-1, j-1);
      printf("\n[t:%f, c:%f, s:%f]\n", t, c, s);

      t = U(:, i);
      U(:, i) = c*t - s*U(:, j);
      U(:, j) = s*t + c*U(:, j); 
 
      for y=1:N
        printf("\t%f", U(1:5, y));
        printf("\t%f", U(6:M, y));
        printf("\n");
      endfor
      printf("¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯\n\n\n"); 
    endfor
    printf("\n(j):(%d)", j-1);
  endfor
until (exit_flag || conv_count-- == 0) % fa finché è falso, ferma quando diventa vero


printf("\n\n\n____________________________________________________________________________________\n");
printf("____________________________________OUT OF DO_______________________________________\n");
for y=1:N
  printf("\t%f", U(1:5, y));
  printf("\t%f", U(6:M, y));
  printf("\n");
endfor
printf("¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯\n\n\n"); 

for j=N:-1:1
  singvals(j)=sqrt(dot(U(:,j), U(:,j)));
endfor
singvals = sort(singvals, "descend");
singvals'

[U2, S2, V2] = svd(A);
%diag(S2)

if(exit_flag)
  fprintf("\n-----------------------STOP AVVENUTO PER SUPERAMENTO LIMITE-----------------------\n");
  printf("LIMIT (eps:%f):\t%2.30f", myeps, limit);
  printf("\nN° CICLI COMPIUTI:\t%d", 100-conv_count);
  printf("\nN° CICLI RIMASTI:\t%d\n", conv_count);
else
  fprintf("\n-----------------------STOP AVVENUTO PER CONVCOUNT-----------------------\n");
endif
endfunction