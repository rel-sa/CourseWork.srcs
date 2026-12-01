module prog_tx (
    input        clk,
    input        rst,
    input        rsp_send,
    input        rsp_ok,
    input        tx_full,
    output       rsp_ready,
    output       tx_req,
    output       tx_write,
    output [7:0] tx_data
);

localparam [7:0] LF = 8'h0A;
localparam [79:0] OK_TEXT  = {"PROG OK",  8'h0D, LF, 8'h00},
                  ERR_TEXT = {"PROG ERR", 8'h0D, LF};

reg        busy;
reg        send_ok;
reg  [3:0] byte_cnt;

wire [79:0] text;

assign rsp_ready = ~busy & ~rst;
assign tx_req    =  busy & ~rst;
assign tx_write  =  tx_req & ~tx_full;
assign text      =  send_ok ? OK_TEXT : ERR_TEXT;
assign tx_data   =  text[79 - 8*byte_cnt -: 8];

always @(posedge clk)
if (rst) begin
    busy     <= 1'b0;
    send_ok  <= 1'b0;
    byte_cnt <= '0;
end else if (rsp_send & rsp_ready) begin
    busy     <= 1'b1;
    send_ok  <= rsp_ok;
    byte_cnt <= '0;
end else if (tx_write) begin
    if (tx_data == LF)
        busy <= 1'b0;
    else
        byte_cnt <= byte_cnt + 1'b1;
end

endmodule
