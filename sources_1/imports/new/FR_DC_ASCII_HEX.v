module FR_DC_ASCII_HEX(
    input  [7:0] ASCII,
    output [3:0] HEX,
    output       HEX_FLG
);
    
assign HEX = {4{ ASCII == 8'h30                  }} & 4'h0 |
             {4{ ASCII == 8'h31                  }} & 4'h1 |
             {4{ ASCII == 8'h32                  }} & 4'h2 |
             {4{ ASCII == 8'h33                  }} & 4'h3 |
             {4{ ASCII == 8'h34                  }} & 4'h4 |
             {4{ ASCII == 8'h35                  }} & 4'h5 |
             {4{ ASCII == 8'h36                  }} & 4'h6 |
             {4{ ASCII == 8'h37                  }} & 4'h7 |
             {4{ ASCII == 8'h38                  }} & 4'h8 |
             {4{ ASCII == 8'h39                  }} & 4'h9 |
             {4{(ASCII == 8'h41 | ASCII == 8'h61)}} & 4'hA |
             {4{(ASCII == 8'h42 | ASCII == 8'h62)}} & 4'hB |
             {4{(ASCII == 8'h43 | ASCII == 8'h63)}} & 4'hC |
             {4{(ASCII == 8'h44 | ASCII == 8'h64)}} & 4'hD |
             {4{(ASCII == 8'h45 | ASCII == 8'h65)}} & 4'hE |
             {4{(ASCII == 8'h46 | ASCII == 8'h66)}} & 4'hF ;
             
assign HEX_FLG = ASCII == 8'h30 | ASCII == 8'h31 |
                 ASCII == 8'h32 | ASCII == 8'h33 |
                 ASCII == 8'h34 | ASCII == 8'h35 |
                 ASCII == 8'h36 | ASCII == 8'h37 |
                 ASCII == 8'h38 | ASCII == 8'h39 |
                 ASCII == 8'h41 | ASCII == 8'h61 |   
                 ASCII == 8'h42 | ASCII == 8'h62 |   
                 ASCII == 8'h43 | ASCII == 8'h63 |
                 ASCII == 8'h44 | ASCII == 8'h64 |
                 ASCII == 8'h45 | ASCII == 8'h65 |
                 ASCII == 8'h46 | ASCII == 8'h66 ;  
                 

endmodule
