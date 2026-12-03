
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