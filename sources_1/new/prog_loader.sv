module prog_loader (
    input         clk,
    input         rst,
    input         cmd_valid,
    input  [ 1:0] cmd_op,
    input  [ 9:0] cmd_addr,
    input  [31:0] cmd_data,
    input         calc_start,
    input         calc_done,
    input         fpu_idle,
    input         rsp_ready,
    output        cmd_ready,
    output reg    programming,
    output        cpu_reset,
    output [ 9:0] prog_addr,
    output [31:0] prog_data,
    output        prog_we,
    output        rsp_send,
    output        rsp_ok
);

localparam [1:0] PROG_BEGIN = 2'd0,
                 PROG_WRITE = 2'd1,
                 PROG_RUN   = 2'd2;

reg  calc_active;
wire begin_ready;
wire cmd_accept;

// CALC остаётся активным от чтения входной FIFO до записи ответа.
assign begin_ready = ~calc_active & ~calc_start & fpu_idle;
assign cmd_ready   = ~rst & rsp_ready & ((cmd_op != PROG_BEGIN) | programming | begin_ready);
assign cmd_accept  = cmd_valid & cmd_ready;

assign rsp_send = cmd_accept;
assign rsp_ok   = (cmd_op == PROG_BEGIN) |
                   (programming & ((cmd_op == PROG_WRITE) | (cmd_op == PROG_RUN)));

assign cpu_reset = rst | programming;
assign prog_addr = cmd_addr;
assign prog_data = cmd_data;
assign prog_we   = programming & cmd_accept & (cmd_op == PROG_WRITE);

always @(posedge clk)
if (rst)
    calc_active <= 1'b0;
else if (calc_start)
    calc_active <= 1'b1;
else if (calc_done)
    calc_active <= 1'b0;

always @(posedge clk)
if (rst)
    programming <= 1'b0;
else if (cmd_accept)
    case (cmd_op)
        PROG_BEGIN: programming <= 1'b1;
        PROG_RUN:   programming <= 1'b0;
        default: ;
    endcase

endmodule
