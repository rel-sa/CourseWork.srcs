module prog_rx (
    input             clk,
    input             rst,
    input             rx_empty,
    input             rx_valid,
    input      [ 7:0] rx_data,
    input             cmd_ready,
    output            rx_read,
    output            cmd_valid,
    output reg [ 1:0] cmd_op,
    output reg [ 9:0] cmd_addr,
    output reg [31:0] cmd_data
);

localparam GET_PREFIX  = 4'd0,
           GET_KEYWORD = 4'd1,
           GET_ADDR    = 4'd2,
           GET_SPACE   = 4'd3,
           GET_DATA    = 4'd4,
           GET_CR      = 4'd5,
           GET_LF      = 4'd6,
           DROP        = 4'd7,
           SEND        = 4'd8;

localparam [1:0] PROG_BEGIN = 2'd0,
                 PROG_WRITE = 2'd1,
                 PROG_RUN   = 2'd2,
                 PROG_ERR   = 2'd3;

localparam [39:0] PREFIX = "PROG ";
localparam [7:0]  CR     = 8'h0D,
                  LF     = 8'h0A;

reg  [ 3:0] state;
reg  [ 2:0] byte_cnt;
reg  [39:0] keyword;

wire [ 7:0] prefix_byte;
wire [ 3:0] hex_digit;
wire        hex_valid;

assign prefix_byte = PREFIX[39 - 8*byte_cnt -: 8];
assign cmd_valid   = (state == SEND) & ~rst;
assign rx_read     = ~rx_empty & ~rx_valid & ~cmd_valid & ~rst;

FR_DC_ASCII_HEX ascii_to_hex (
    .ASCII  (rx_data),
    .HEX    (hex_digit),
    .HEX_FLG(hex_valid)
);

always @(posedge clk)
if (rst) begin
    state    <= GET_PREFIX;
    byte_cnt <= '0;
    keyword  <= '0;
    cmd_op   <= '0;
    cmd_addr <= '0;
    cmd_data <= '0;
end else if (state == SEND) begin
    if (cmd_ready)
        state <= GET_PREFIX;
end else if (rx_valid) begin
    // После LF выдаём команду или признак ошибки кадра.
    if (rx_data == LF) begin
        byte_cnt <= '0;
        state    <= SEND;
        if (state != GET_LF)
            cmd_op <= PROG_ERR;
    end else begin
        case (state)
            GET_PREFIX:
                if (rx_data != prefix_byte)
                    state <= DROP;
                else if (byte_cnt == 3'd4) begin
                    state    <= GET_KEYWORD;
                    byte_cnt <= '0;
                    keyword  <= '0;
                end else
                    byte_cnt <= byte_cnt + 1'b1;

            GET_KEYWORD:
                if ((rx_data == CR) && (byte_cnt == 3'd5) && (keyword == "BEGIN")) begin
                    state  <= GET_LF;
                    cmd_op <= PROG_BEGIN;
                end else if ((rx_data == CR) && (byte_cnt == 3'd3) && (keyword == "RUN")) begin
                    state  <= GET_LF;
                    cmd_op <= PROG_RUN;
                end else if ((rx_data == " ") && (byte_cnt == 3'd5) && (keyword == "WRITE")) begin
                    state    <= GET_ADDR;
                    cmd_op   <= PROG_WRITE;
                    byte_cnt <= '0;
                end else if ((rx_data == CR) || (rx_data == " ") || (byte_cnt == 3'd5))
                    state <= DROP;
                else begin
                    keyword  <= {keyword[31:0], rx_data};
                    byte_cnt <= byte_cnt + 1'b1;
                end

            GET_ADDR:
                if (~hex_valid || ((byte_cnt == 3'd0) && (hex_digit > 4'd3)))
                    state <= DROP;
                else begin
                    cmd_addr <= {cmd_addr[5:0], hex_digit};
                    if (byte_cnt == 3'd2) begin
                        state    <= GET_SPACE;
                        byte_cnt <= '0;
                    end else
                        byte_cnt <= byte_cnt + 1'b1;
                end

            GET_SPACE:
                state <= (rx_data == " ") ? GET_DATA : DROP;

            GET_DATA:
                if (~hex_valid)
                    state <= DROP;
                else begin
                    cmd_data <= {cmd_data[27:0], hex_digit};
                    if (byte_cnt == 3'd7)
                        state <= GET_CR;
                    else
                        byte_cnt <= byte_cnt + 1'b1;
                end

            GET_CR:  state <= (rx_data == CR) ? GET_LF : DROP;
            GET_LF:  state <= DROP;
            DROP:    ;
            default: state <= GET_PREFIX;
        endcase
    end
end

endmodule
