module uart_cfg_rx #(
    parameter CLK_HZ = 100_000_000
)(
    input             clk,
    input             rst,
    input             rx_empty,
    input             rx_valid,
    input      [ 7:0] rx_data,
    input             cmd_ready,
    output            rx_read,
    output            cmd_valid,
    output reg        cmd_ok,
    output reg [15:0] cmd_div,
    output reg [ 1:0] cmd_parity,
    output reg        cmd_stop2
);

localparam GET_PREFIX = 4'd0,
           GET_BAUD   = 4'd1,
           GET_PARITY = 4'd2,
           GET_SPACE  = 4'd3,
           GET_STOP   = 4'd4,
           GET_CR     = 4'd5,
           GET_LF     = 4'd6,
           DROP       = 4'd7,
           SEND       = 4'd8;

localparam [71:0] PREFIX = "UART SET ";
localparam [ 7:0] CR     = 8'h0D,
                  LF     = 8'h0A;

localparam [1:0] PAR_NONE = 2'd0,
                 PAR_EVEN = 2'd1,
                 PAR_ODD  = 2'd2;

localparam [15:0] DIV_9600   = (CLK_HZ + 4*9600  ) / (8*9600  ),
                  DIV_19200  = (CLK_HZ + 4*19200 ) / (8*19200 ),
                  DIV_38400  = (CLK_HZ + 4*38400 ) / (8*38400 ),
                  DIV_57600  = (CLK_HZ + 4*57600 ) / (8*57600 ),
                  DIV_115200 = (CLK_HZ + 4*115200) / (8*115200);

reg  [ 3:0] state;
reg  [ 3:0] byte_cnt;
reg  [47:0] baud_text;
reg  [15:0] baud_div;

wire [ 7:0] prefix_byte;
wire        baud_digit;

assign prefix_byte = PREFIX[71 - 8*byte_cnt -: 8];
assign baud_digit  = (rx_data >= "0") & (rx_data <= "9");
assign cmd_valid   = (state == SEND) & ~rst;
assign rx_read     = ~rx_empty & ~rx_valid & ~cmd_valid & ~rst;

always @*
    case (baud_text)
        "9600":   baud_div = DIV_9600;
        "19200":  baud_div = DIV_19200;
        "38400":  baud_div = DIV_38400;
        "57600":  baud_div = DIV_57600;
        "115200": baud_div = DIV_115200;
        default:  baud_div = '0;
    endcase

always @(posedge clk)
if (rst) begin
    state      <= GET_PREFIX;
    byte_cnt   <= '0;
    baud_text  <= '0;
    cmd_ok     <= 1'b0;
    cmd_div    <= '0;
    cmd_parity <= PAR_ODD;
    cmd_stop2  <= 1'b1;
end else if (state == SEND) begin
    if (cmd_ready)
        state <= GET_PREFIX;
end else if (rx_valid) begin
    if (rx_data == LF) begin
        state    <= SEND;
        byte_cnt <= '0;
        cmd_ok   <= (state == GET_LF);
    end else begin
        case (state)
            GET_PREFIX:
                if (rx_data != prefix_byte)
                    state <= DROP;
                else if (byte_cnt == 4'd8) begin
                    state     <= GET_BAUD;
                    byte_cnt  <= '0;
                    baud_text <= '0;
                end else
                    byte_cnt <= byte_cnt + 1'b1;

            GET_BAUD:
                if ((rx_data == " ") && (baud_div != 16'd0)) begin
                    state   <= GET_PARITY;
                    cmd_div <= baud_div;
                end else if (baud_digit && (byte_cnt < 4'd6)) begin
                    baud_text <= {baud_text[39:0], rx_data};
                    byte_cnt  <= byte_cnt + 1'b1;
                end else
                    state <= DROP;

            GET_PARITY:
                case (rx_data)
                    "N": begin
                        cmd_parity <= PAR_NONE;
                        state      <= GET_SPACE;
                    end
                    "E": begin
                        cmd_parity <= PAR_EVEN;
                        state      <= GET_SPACE;
                    end
                    "O": begin
                        cmd_parity <= PAR_ODD;
                        state      <= GET_SPACE;
                    end
                    default: state <= DROP;
                endcase

            GET_SPACE: state <= (rx_data == " ") ? GET_STOP : DROP;

            GET_STOP:
                if ((rx_data == "1") || (rx_data == "2")) begin
                    cmd_stop2 <= (rx_data == "2");
                    state     <= GET_CR;
                end else
                    state <= DROP;

            GET_CR:  state <= (rx_data == CR) ? GET_LF : DROP;
            GET_LF:  state <= DROP;
            DROP:    ;
            default: state <= DROP;
        endcase
    end
end

endmodule
