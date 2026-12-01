module cmd_rx #(
    parameter IS_DOUBLE   = 1,
    
    localparam DATA_W     = IS_DOUBLE ? 64 : 32,
    localparam HEX_DIGITS = DATA_W / 4
)(
    input                     clk,
    input                     rst,
    input                     rx_empty,
    input                     rx_valid,
    input      [         7:0] rx_data,
    input                     cmd_ready,
    output                    rx_read,
    output                    cmd_valid,
    output reg [DATA_W - 1:0] cmd_op1,
    output reg [DATA_W - 1:0] cmd_op2
);

localparam GET_C1  = 4'd0,
           GET_A   = 4'd1,
           GET_L   = 4'd2,
           GET_C2  = 4'd3,
           SPACE_1 = 4'd4,
           OP1     = 4'd5,
           SPACE_2 = 4'd6,
           OP2     = 4'd7,
           GET_CR  = 4'd8,
           GET_LF  = 4'd9,
           DROP    = 4'd10,
           SEND    = 4'd11;

localparam CR = 8'h0D,
           LF = 8'h0A;

reg  [3:0] state;
reg  [3:0] digit_cnt;

wire [3:0] error_state;
wire [3:0] hex_digit;
wire       hex_valid;
wire       op1_digit;
wire       op2_digit;

assign cmd_valid = (state == SEND) & ~rst;
assign rx_read   = ~rx_empty & ~rx_valid & ~cmd_valid & ~rst;

FR_DC_ASCII_HEX ascii_to_hex (
    .ASCII  (rx_data),
    .HEX    (hex_digit),
    .HEX_FLG(hex_valid)
);

assign op1_digit = (state == OP1) & rx_valid & hex_valid;
assign op2_digit = (state == OP2) & rx_valid & hex_valid;

// Если ошибочный байт уже был LF, начинаем следующую строку сразу.
assign error_state = (rx_data == LF) ? GET_C1 : DROP;

always @(posedge clk)
if (rst)
    state <= GET_C1;
else if (state == SEND) begin
    if (cmd_ready)
        state <= GET_C1;
end else if (rx_valid) begin
    case (state)
        GET_C1:  state <= (rx_data == "C") ? GET_A   : error_state;
        GET_A:   state <= (rx_data == "A") ? GET_L   : error_state;
        GET_L:   state <= (rx_data == "L") ? GET_C2  : error_state;
        GET_C2:  state <= (rx_data == "C") ? SPACE_1 : error_state;
        SPACE_1: state <= (rx_data == " ") ? OP1     : error_state;

        OP1:
            if (~hex_valid)
                state <= error_state;
            else if (digit_cnt == HEX_DIGITS - 1)
                state <= SPACE_2;

        SPACE_2: state <= (rx_data == " ") ? OP2     : error_state;

        OP2:
            if (~hex_valid)
                state <= error_state;
            else if (digit_cnt == HEX_DIGITS - 1)
                state <= GET_CR;

        GET_CR:  state <= (rx_data == CR)  ? GET_LF  : error_state;
        GET_LF:  state <= (rx_data == LF)  ? SEND    : error_state;

        DROP:
            if (rx_data == LF)
                state <= GET_C1;

        default: 
                state <= GET_C1;
    endcase
end

always @(posedge clk)
if (rst)
    digit_cnt <= 4'd0;
else if ((state != OP1) & (state != OP2))
    digit_cnt <= 4'd0;
else if (op1_digit | op2_digit)
    digit_cnt <= digit_cnt + 1'b1;

always @(posedge clk)
if (rst)
    cmd_op1 <= {DATA_W{1'b0}};
else if (op1_digit)
    cmd_op1 <= {cmd_op1[DATA_W - 5:0], hex_digit};

always @(posedge clk)
if (rst)
    cmd_op2 <= {DATA_W{1'b0}};
else if (op2_digit)
    cmd_op2 <= {cmd_op2[DATA_W - 5:0], hex_digit};

endmodule