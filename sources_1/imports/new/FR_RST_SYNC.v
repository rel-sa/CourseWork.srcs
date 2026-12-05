module FR_RST_SYNC(
    input  CLK,
    input  SYS_NRST,
    output RST
);

(* ASYNC_REG = "TRUE" *)
reg [1:0] SYNC = 2'b11;

always @(posedge CLK)
    SYNC <= {SYNC[0], ~SYS_NRST};

assign RST = SYNC[1];

endmodule