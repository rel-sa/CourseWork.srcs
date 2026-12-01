module FR_DC_HEX_ASCII(
    input  [3:0] HEX,
    output [7:0] ASCII
);
    
assign ASCII = {8{HEX == 4'h0}} & 8'h30 |
               {8{HEX == 4'h1}} & 8'h31 |
               {8{HEX == 4'h2}} & 8'h32 |
               {8{HEX == 4'h3}} & 8'h33 |
               {8{HEX == 4'h4}} & 8'h34 |
               {8{HEX == 4'h5}} & 8'h35 |
               {8{HEX == 4'h6}} & 8'h36 |
               {8{HEX == 4'h7}} & 8'h37 |
               {8{HEX == 4'h8}} & 8'h38 |
               {8{HEX == 4'h9}} & 8'h39 |
               {8{HEX == 4'hA}} & 8'h41 |
               {8{HEX == 4'hB}} & 8'h42 |
               {8{HEX == 4'hC}} & 8'h43 |
               {8{HEX == 4'hD}} & 8'h44 |
               {8{HEX == 4'hE}} & 8'h45 |
               {8{HEX == 4'hF}} & 8'h46 ;

endmodule
