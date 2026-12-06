module board_top #(
    parameter IS_DOUBLE      = 1,
    parameter PROG_INIT_FILE = "calc_program.mem",
    parameter FIFO_SIZE      = 8
)(
    input  clk,
    input  SYS_NRST,
    input  uart_rxd,
    output uart_txd
);

wire clk_125;
wire clk_140;
wire clk_locked;
wire system_nrst;

assign system_nrst = clk_locked;

clk_wiz_0 clock_gen (
    .clk_in1 (clk),
    .reset   (~SYS_NRST),
    .clk_out1(clk_140),
    .clk_out2(clk_125),
    .locked  (clk_locked)
);

system_top #(
    .IS_DOUBLE     (IS_DOUBLE),
    .PROG_INIT_FILE(PROG_INIT_FILE),
    .FIFO_SIZE     (FIFO_SIZE)
) system (
    .fpu_clk (clk_140),
    .clk     (clk_125),
    .SYS_NRST(system_nrst),
    .uart_rxd(uart_rxd),
    .uart_txd(uart_txd)
);

endmodule