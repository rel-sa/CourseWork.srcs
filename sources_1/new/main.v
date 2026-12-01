module main (
    input         clk,
    input         rst,
    input         run,
    input  [63:0] op1,
    input  [63:0] op2,
    output        busy,
    output        valid,
    output [63:0] result,
    output [ 4:0] exceptions
);

fp_core_ip_0 dut (
    .clk       (clk),
    .rst       (rst),
    .run       (run),
    .op1       (op1),
    .op2       (op2),
    .busy      (busy),
    .valid     (valid),
    .result    (result),
    .exceptions(exceptions)
);

endmodule
