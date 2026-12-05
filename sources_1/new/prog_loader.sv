module prog_loader #(
    parameter FIFO_SIZE = 8,

    localparam COUNT_W = $clog2(3*FIFO_SIZE + 4)
)(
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

reg [COUNT_W - 1:0] calc_pending; // Число принятых запросов без готового ответа.

wire begin_ready;
wire cmd_accept;

assign begin_ready = (calc_pending == 0) & ~calc_start & fpu_idle;
assign cmd_ready   = ~rst & rsp_ready &
                     ((cmd_op != PROG_BEGIN) | programming | begin_ready);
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
    calc_pending <= {COUNT_W{1'b0}};
else if (calc_start & ~calc_done)
    calc_pending <= calc_pending + 1'b1;
else if (calc_done & ~calc_start & (calc_pending != 0))
    calc_pending <= calc_pending - 1'b1;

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