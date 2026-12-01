module fp_core_ip #(
    parameter integer IS_DOUBLE  = 1,
    parameter integer OPERATION  = 3,
    parameter integer ROUND_MODE = 0
)(
    input                         clk,
    input                         rst,
    input                         run,
    input  [31 + 32*IS_DOUBLE:0]  op1,
    input  [31 + 32*IS_DOUBLE:0]  op2,
    output                        busy,
    output                        valid,
    output [31 + 32*IS_DOUBLE:0]  result,
    output [                4:0]  exceptions
);

top #(
    .IS_DOUBLE (IS_DOUBLE),
    .OPERATION (OPERATION),
    .ROUND_MODE(ROUND_MODE)
) core (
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
