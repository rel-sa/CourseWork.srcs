module uart_cmd_dispatch (
    input        clk,
    input        rst,
    input        rx_empty,
    input        rx_valid,
    input  [7:0] rx_data,
    input        calc_rx_read,
    input        prog_rx_read,
    input        cfg_rx_read,
    input        cfg_rx_flush,
    output       rx_read,
    output       calc_rx_valid,
    output       prog_rx_valid,
    output       cfg_rx_valid
);

localparam IDLE = 3'd0,
           CALC = 3'd1,
           PROG = 3'd2,
           CFG  = 3'd3,
           DROP = 3'd4;

localparam LF = 8'h0A;

reg  [2:0] state;

wire       start_calc;
wire       start_prog;
wire       start_cfg;
wire       read_frame;

assign start_calc = (state == IDLE) & (rx_data == "C");
assign start_prog = (state == IDLE) & (rx_data == "P");
assign start_cfg  = (state == IDLE) & (rx_data == "U");

assign calc_rx_valid = rx_valid & ~rst & ~cfg_rx_flush & ((state == CALC) | start_calc);
assign prog_rx_valid = rx_valid & ~rst & ~cfg_rx_flush & ((state == PROG) | start_prog);
assign cfg_rx_valid  = rx_valid & ~rst & ~cfg_rx_flush & ((state == CFG ) | start_cfg );

// В IDLE ещё неизвестно, какому обработчику пойдёт первый байт.
assign read_frame = cfg_rx_flush    ?  1'b1                                   :
                    (state == IDLE) ? (calc_rx_read & prog_rx_read & cfg_rx_read) :
                    (state == CALC) ?  calc_rx_read                            :
                    (state == PROG) ?  prog_rx_read                            :
                    (state == CFG ) ?  cfg_rx_read                             :
                                       1'b1;

assign rx_read = read_frame & ~rx_empty & ~rx_valid & ~rst;

always @(posedge clk)
if (rst || cfg_rx_flush)
    state <= IDLE;
else if (rx_valid) begin
    if (rx_data == LF)
        state <= IDLE;
    else if (state == IDLE)
        case (rx_data)
            "C":     state <= CALC;
            "P":     state <= PROG;
            "U":     state <= CFG;
            default: state <= DROP;
        endcase
end

endmodule
