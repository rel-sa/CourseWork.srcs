module mmio #(
    parameter IS_DOUBLE = 1,

    localparam DATA_W   = IS_DOUBLE ? 64 : 32
)(
    input                     clk,
    input                     rst,
    input                     bus_valid,
    input                     bus_write,
    input      [        10:0] bus_addr,
    input      [        31:0] bus_wdata,
    input                     req_empty,
    input                     req_valid,
    input      [DATA_W - 1:0] req_op1,
    input      [DATA_W - 1:0] req_op2,
    input                     bridge_req_ready,
    input                     bridge_resp_valid,
    input      [DATA_W - 1:0] bridge_result,
    input      [         4:0] bridge_exceptions,
    input                     resp_full,
    output                    bus_ready,
    output     [        31:0] bus_rdata,
    output                    bridge_req_valid,
    output     [DATA_W - 1:0] bridge_op1,
    output     [DATA_W - 1:0] bridge_op2,
    output                    bridge_resp_ready,
    output                    resp_write,
    output                    req_read,
    output     [DATA_W - 1:0] resp_result,
    output reg [         4:0] resp_exceptions
);

localparam REQ_STATUS = 11'h400,
           REQ_POP    = 11'h401,
           REQ_OP1_LO = 11'h402,
           REQ_OP1_HI = 11'h403,
           REQ_OP2_LO = 11'h404,
           REQ_OP2_HI = 11'h405;
           
localparam FPU_STATUS    = 11'h410,
           FPU_START     = 11'h411,
           FPU_OP1_LO    = 11'h412,
           FPU_OP1_HI    = 11'h413,
           FPU_OP2_LO    = 11'h414,
           FPU_OP2_HI    = 11'h415,
           FPU_RESULT_LO = 11'h416,
           FPU_RESULT_HI = 11'h417,
           FPU_FLAGS     = 11'h418,
           FPU_ACK       = 11'h419;
           
localparam RESP_STATUS    = 11'h420,
           RESP_RESULT_LO = 11'h421,
           RESP_RESULT_HI = 11'h422,
           RESP_FLAGS     = 11'h423,
           RESP_PUSH      = 11'h424;

reg  [63:0] req_op1_reg;
reg  [63:0] req_op2_reg;
reg         pop_pending;

reg  [63:0] fpu_op1_reg;
reg  [63:0] fpu_op2_reg;
reg  [63:0] resp_result_reg;

wire        save_req;
wire        wait_resp_space;
wire        write_access;
wire [63:0] bridge_result_ext;

assign req_read        = (bus_addr == REQ_POP)   & bus_valid & bus_write &
                         ~pop_pending & ~req_empty & ~rst;
assign save_req        =  pop_pending & req_valid;
assign wait_resp_space = (bus_addr == RESP_PUSH) & bus_write & resp_full;
assign bus_ready       =  bus_valid & ~rst & 
                         (pop_pending ?  req_valid                      : 
                                        (~req_read & ~wait_resp_space)) ;
assign write_access    =  bus_write & bus_ready;

assign bridge_req_valid  = write_access & (bus_addr == FPU_START) & bridge_req_ready ;
assign bridge_resp_ready = write_access & (bus_addr == FPU_ACK  ) & bridge_resp_valid;
assign bridge_op1        = fpu_op1_reg[DATA_W - 1:0];
assign bridge_op2        = fpu_op2_reg[DATA_W - 1:0];
assign bridge_result_ext = {{(64 - DATA_W){1'b0}}, bridge_result};

assign resp_write  = write_access & (bus_addr == RESP_PUSH);
assign resp_result = resp_result_reg[DATA_W - 1:0];

assign bus_rdata = {32{bus_addr == REQ_STATUS   }} & {31'd0, ~req_empty}                          |
                   {32{bus_addr == REQ_OP1_LO   }} &  req_op1_reg[31: 0]                          |
                   {32{bus_addr == REQ_OP1_HI   }} &  req_op1_reg[63:32]                          |
                   {32{bus_addr == REQ_OP2_LO   }} &  req_op2_reg[31: 0]                          |
                   {32{bus_addr == REQ_OP2_HI   }} &  req_op2_reg[63:32]                          |
                   {32{bus_addr == FPU_STATUS   }} & {30'd0, bridge_resp_valid, bridge_req_ready} |
                   {32{bus_addr == FPU_RESULT_LO}} &  bridge_result_ext[31: 0]                    |
                   {32{bus_addr == FPU_RESULT_HI}} &  bridge_result_ext[63:32]                    |
                   {32{bus_addr == FPU_FLAGS    }} & {27'd0, bridge_exceptions}                   |
                   {32{bus_addr == RESP_STATUS  }} & {31'd0, ~resp_full}                          ;

always @(posedge clk)
if (rst)
    pop_pending <= 1'b0;
else if (req_read)
    pop_pending <= 1'b1;
else if (save_req)
    pop_pending <= 1'b0;
    
always @(posedge clk)
if (rst) begin
    req_op1_reg <= 64'd0;
    req_op2_reg <= 64'd0;
end else if (save_req) begin
    req_op1_reg <= {{(64 - DATA_W){1'b0}}, req_op1};
    req_op2_reg <= {{(64 - DATA_W){1'b0}}, req_op2};
end

always @(posedge clk)
if (rst) begin
    fpu_op1_reg      <= 64'd0;
    fpu_op2_reg      <= 64'd0;
    resp_result_reg  <= 64'd0;
    resp_exceptions  <=  5'd0;
end else if (write_access) begin
    case (bus_addr)
        FPU_OP1_LO:     fpu_op1_reg[31: 0]     <= bus_wdata     ;
        FPU_OP1_HI:     fpu_op1_reg[63:32]     <= bus_wdata     ;
        FPU_OP2_LO:     fpu_op2_reg[31: 0]     <= bus_wdata     ;
        FPU_OP2_HI:     fpu_op2_reg[63:32]     <= bus_wdata     ;
        RESP_RESULT_LO: resp_result_reg[31: 0] <= bus_wdata     ;
        RESP_RESULT_HI: resp_result_reg[63:32] <= bus_wdata     ;
        RESP_FLAGS:     resp_exceptions        <= bus_wdata[4:0];
        default: ;
    endcase
end

endmodule
