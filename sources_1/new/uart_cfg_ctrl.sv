module uart_cfg_ctrl (
    input              clk,
    input              rst,
    input              cmd_valid,
    input              cmd_ok,
    input      [15:0]  cmd_div,
    input      [ 1:0]  cmd_parity,
    input              cmd_stop2,
    input              tx_full,
    input              cfg_ready,
    output             cmd_ready,
    output             tx_req,
    output             tx_write,
    output     [ 7:0]  tx_data,
    output             rx_flush,
    output             cfg_valid,
    output reg [15:0]  cfg_div,
    output reg [ 1:0]  cfg_parity,
    output reg         cfg_stop2
);

localparam IDLE       = 2'd0,
           SEND       = 2'd1,
           WAIT_APPLY = 2'd2;

localparam [ 7:0] LF       = 8'h0A;
localparam [79:0] OK_TEXT  = {"UART OK",  8'h0D, LF, 8'h00},
                  ERR_TEXT = {"UART ERR", 8'h0D, LF};

reg  [1:0] state;
reg  [3:0] byte_cnt;
reg        send_ok;

wire [79:0] text;

assign cmd_ready = (state == IDLE) & ~rst;
assign tx_req    = (state != IDLE) & ~rst;
assign tx_write  = (state == SEND) & ~tx_full & ~rst;
assign text      = send_ok ? OK_TEXT : ERR_TEXT;
assign tx_data   = text[79 - 8*byte_cnt -: 8];

assign rx_flush  = tx_req & send_ok;
assign cfg_valid = (state == WAIT_APPLY) & ~rst;

always @(posedge clk)
if (rst) begin
    state      <= IDLE;
    byte_cnt   <= '0;
    send_ok    <= 1'b0;
    cfg_div    <= '0;
    cfg_parity <= '0;
    cfg_stop2  <= 1'b0;
end else
    case (state)
        IDLE:
            if (cmd_valid) begin
                state      <= SEND;
                byte_cnt   <= '0;
                send_ok    <= cmd_ok;
                cfg_div    <= cmd_div;
                cfg_parity <= cmd_parity;
                cfg_stop2  <= cmd_stop2;
            end

        SEND:
            if (tx_write) begin
                if (tx_data == LF)
                    state <= send_ok ? WAIT_APPLY : IDLE;
                else
                    byte_cnt <= byte_cnt + 1'b1;
            end

        WAIT_APPLY:
            if (cfg_ready)
                state <= IDLE;

        default: state <= IDLE;
    endcase

endmodule
