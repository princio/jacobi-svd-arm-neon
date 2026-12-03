 function JacobiRotation()
 clc
 
 more off
 
 A= sprandsym(5, 1);
 
 A=full(A);
 X=A;
 J = eye(5);
 B = A;

 
while(0.01 <=  OffDiagNorm(B))
  for k=1:4
    for l=k+1:5
     if(B(k, l) != 0)
       tao = ( B(l, l) - B(k, k) ) / ( 2 * B(k, l) );
       t=sign(tao)/( abs(tao) + sqrt( tao^2 + 1 ) );
       c = 1/sqrt (t^2 + 1);
       s = c*t;
       p = s / ( 1 + c );
     else
       c=1;
       s=0;
     endif
     
     G=eye(5);
     G(k, k) = G(l, l) = c;
     G(k, l) = s;
     G(l, k) = -s;
     
     B=G'*B*G;
    endfor
  endfor
OffDiagNorm(B)
endwhile
 A
 B
 endfunction
 
 function off_norm = OffDiagNorm(A)
   M=size(A,1);
   N=size(A,2);
   
   off_norm=0;
   for k=1:M
     for l=1:M
       if(k!=l)
         off_norm += A(k, l)^2;
       endif
     endfor
   endfor
   off_norm
 endfunction
 