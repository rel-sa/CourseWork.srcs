module uart_tx_arbiter (
    input        clk,
    input        rst,
    input        tx_full,
    input        calc_tx_write,
    input  [7:0] calc_tx_data,
    input        prog_tx_req,
    input        prog_tx_write,
    input  [7:0] prog_tx_data,
    input        cfg_tx_req,
    input        cfg_tx_write,
    input  [7:0] cfg_tx_data,
    output       calc_tx_full,
    output       prog_tx_full,
    output       cfg_tx_full,
    output       tx_write,
    output [7:0] tx_data
);

localparam IDLE = 2'd0,
           CALC = 2'd1,
           PROG = 2'd2,
           CFG  = 2'd3;

localparam LF = 8'h0A;

reg  [1:0] state;
wire       select_prog;
wire       select_cfg;

assign select_cfg   = (state == CFG ) | ((state == IDLE) &  cfg_tx_req);
assign select_prog  = (state == PROG) | ((state == IDLE) & ~cfg_tx_req & prog_tx_req);
assign calc_tx_full = tx_full | select_cfg | select_prog;
assign prog_tx_full = tx_full | ~select_prog;
assign cfg_tx_full  = tx_full | ~select_cfg;

assign tx_write     = select_cfg  ? cfg_tx_write  :
                      select_prog ? prog_tx_write :
                                    calc_tx_write;
assign tx_data      = select_cfg  ? cfg_tx_data   :
                      select_prog ? prog_tx_data  :
                                    calc_tx_data;

// ƒл€ CFG держим TX за контроллером до применени€ настроек.
always @(posedge clk)
if (rst)
    state <= IDLE;
else if (state == CFG) begin
    if (~cfg_tx_req)
        state <= IDLE;
end else if (tx_write) begin
    if (select_cfg)
        state <= CFG;
    else if (tx_data == LF)
        state <= IDLE;
    else
        state <= select_prog ? PROG : CALC;
end

endmodule
