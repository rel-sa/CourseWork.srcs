module cmd_tx #(
    parameter IS_DOUBLE   = 1,
    
    localparam DATA_W     = IS_DOUBLE ? 64 : 32,
    localparam HEX_DIGITS = DATA_W / 4
)(
    input                 clk, 
    input                 rst,
    input                 resp_empty,
    input                 resp_valid,
    input  [DATA_W - 1:0] resp_result,
    input  [         4:0] resp_exceptions,
    input                 tx_full,
    output                resp_read,
    output                tx_write,
    output [         7:0] tx_data
);

localparam IDLE          = 4'd0,
           WAIT_DATA     = 4'd1,
           SEND_O        = 4'd2,
           SEND_K        = 4'd3,
           SPACE_1       = 4'd4,
           SEND_RESULT   = 4'd5,
           SPACE_2       = 4'd6,
           SEND_FLAGS_HI = 4'd7,
           SEND_FLAGS_LO = 4'd8,
           SEND_CR       = 4'd9,
           SEND_LF       = 4'd10;

reg [         3:0] state;
reg [DATA_W - 1:0] result_reg;
reg [         4:0] exceptions_reg;
reg [         3:0] digit_cnt;

wire [        3:0] hex_digit;
wire [        7:0] ascii_digit;
wire               load_resp;

assign resp_read = (state == IDLE     ) & ~resp_empty & ~rst ;
assign load_resp = (state == WAIT_DATA) &  resp_valid        ;
assign tx_write  = (state >= SEND_O   ) & (state <= SEND_LF) & ~tx_full & ~rst;

assign hex_digit = (state == SEND_FLAGS_HI) ? {3'b000, exceptions_reg[4]}        :
                   (state == SEND_FLAGS_LO) ?          exceptions_reg[3:0]       :
                                               result_reg[DATA_W - 1:DATA_W - 4] ;

FR_DC_HEX_ASCII hex_to_ascii (
    .HEX  (hex_digit),
    .ASCII(ascii_digit)
);

assign tx_data = {8{state == SEND_O       }} & "O"         |
                 {8{state == SEND_K       }} & "K"         |
                 {8{state == SPACE_1      }} & " "         |
                 {8{state == SPACE_2      }} & " "         |
                 {8{state == SEND_RESULT  }} & ascii_digit |
                 {8{state == SEND_FLAGS_HI}} & ascii_digit |
                 {8{state == SEND_FLAGS_LO}} & ascii_digit |
                 {8{state == SEND_CR      }} & 8'h0D       |
                 {8{state == SEND_LF      }} & 8'h0A       ;

always @(posedge clk)
if (rst)
    state <= IDLE;
else if (resp_read)
    state <= WAIT_DATA;
else if (load_resp)
    state <= SEND_O;
else if (tx_write) begin
    case (state)
        SEND_O       : state <= SEND_K       ;
        SEND_K       : state <= SPACE_1      ;
        SPACE_1      : state <= SEND_RESULT  ;
        
        SEND_RESULT  :
            if (digit_cnt == HEX_DIGITS - 1)
                       state <= SPACE_2      ;
        
        SPACE_2      : state <= SEND_FLAGS_HI;
        SEND_FLAGS_HI: state <= SEND_FLAGS_LO;
        SEND_FLAGS_LO: state <= SEND_CR      ;
        SEND_CR      : state <= SEND_LF      ;
        SEND_LF      : state <= IDLE         ;
        default      : state <= IDLE         ;
    endcase
end

always @(posedge clk)
if (rst)
    digit_cnt <= 4'd0;
else if (state != SEND_RESULT)
    digit_cnt <= 4'd0;
else if (tx_write)
    digit_cnt <= digit_cnt + 1'b1;
    
always @(posedge clk)
if (rst)
    result_reg <= {DATA_W{1'b0}};
else if (load_resp)
    result_reg <= resp_result;
else if ((state == SEND_RESULT) & tx_write)
    result_reg <= {result_reg[DATA_W - 5:0], 4'b0000};
    
always @(posedge clk)
if (rst)
    exceptions_reg <= 5'd0;
else if (load_resp)
    exceptions_reg <= resp_exceptions;
    
endmodule
