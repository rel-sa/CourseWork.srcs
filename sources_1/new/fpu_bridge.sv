module fpu_bridge #(
    parameter IS_DOUBLE = 1,
    
    localparam DATA_W     = IS_DOUBLE ? 64 : 32
)(
    input                     clk,
    input                     rst,
    input                     req_valid,
    input      [DATA_W - 1:0] operand1,
    input      [DATA_W - 1:0] operand2,
    input                     fpu_busy,
    input                     fpu_valid,
    input      [DATA_W - 1:0] fpu_result,
    input      [         4:0] fpu_exceptions,
    input                     resp_ready,
    output                    req_ready,
    output                    fpu_run,
    output reg [DATA_W - 1:0] fpu_op1,
    output reg [DATA_W - 1:0] fpu_op2,          
    output                    resp_valid,
    output reg [DATA_W - 1:0] resp_result,
    output reg [         4:0] resp_exceptions
);

localparam IDLE        = 2'd0,
           START       = 2'd1,
           WAIT_RESULT = 2'd2,
           SEND        = 2'd3;

reg [1:0] state;

wire req_accept;
wire save_resp;

assign req_ready  = (state == IDLE       ) & ~rst;
assign req_accept =  req_valid             &  req_ready;
assign fpu_run    = (state == START      ) & ~fpu_busy & ~rst;
assign save_resp  = (state == WAIT_RESULT) & fpu_valid;
assign resp_valid = (state == SEND       ) & ~rst;

always @(posedge clk)
if (rst)
    state <= IDLE;
else
    case (state)
        IDLE:
            if (req_accept)
                state <= START;

        START:
            if (fpu_run)
                state <= WAIT_RESULT;

        WAIT_RESULT:
            if (save_resp)
                state <= SEND;

        SEND:
            if (resp_ready)
                state <= IDLE;

        default: state <= IDLE;
    endcase

always @(posedge clk)
if (rst) begin
    fpu_op1 <= {DATA_W{1'b0}};
    fpu_op2 <= {DATA_W{1'b0}};
end else if (req_accept) begin
    fpu_op1 <= operand1;
    fpu_op2 <= operand2;
end

always @(posedge clk)
if (rst) begin
    resp_result     <= {DATA_W{1'b0}};
    resp_exceptions <= 5'd0;
end else if (save_resp) begin
    resp_result     <= fpu_result;
    resp_exceptions <= fpu_exceptions;
end

endmodule
