module uart_buffered #(
    parameter RX_FIFO_SIZE = 16,
    parameter TX_FIFO_SIZE = 16,
    parameter [15:0] DEFAULT_DIV = 16'd651
)(
    input         clk,
    input         rst,
    input         uart_rxd,
    input         rx_read,
    input         tx_write,
    input  [ 7:0] tx_data,
    input         cfg_valid,
    input  [15:0] cfg_div,
    input  [ 1:0] cfg_parity,
    input         cfg_stop2,
    output [ 7:0] rx_data,
    output        uart_txd,
    output        rx_empty,
    output        rx_valid,
    output        tx_full,
    output        cfg_ready
);

localparam [1:0] PAR_ODD = 2'd2;

reg  [15:0] uart_div;
reg  [ 1:0] uart_parity;
reg         uart_stop2;
wire        cfg_apply;

wire [9:0] uart_rx_data;
wire       uart_rx_valid;
wire       uart_tx_ready;
wire       uart_rx_idle;

wire       rx_fifo_write;
wire       tx_fifo_read;
wire [7:0] tx_fifo_data;
wire       tx_fifo_valid;
wire       tx_fifo_empty;

assign rx_fifo_write = uart_rx_valid & ~(|uart_rx_data[9:8]);

// Блокируем следующее чтение, пока UART принимает вычитанный байт.
assign tx_fifo_read  = uart_tx_ready & ~tx_fifo_empty & ~tx_fifo_valid;

assign cfg_ready = ~rst & uart_rx_idle & rx_empty & ~rx_valid &
                          uart_tx_ready & tx_fifo_empty & ~tx_fifo_valid & ~tx_write;
assign cfg_apply = cfg_valid & cfg_ready;

always @(posedge clk)
if (rst) begin
    uart_div    <= DEFAULT_DIV;
    uart_parity <= PAR_ODD;
    uart_stop2  <= 1'b1;
end else if (cfg_apply) begin
    uart_div    <= cfg_div;
    uart_parity <= cfg_parity;
    uart_stop2  <= cfg_stop2;
end

FR_UART uart (
    .CLK     (clk),
    .RST     (rst),
    .RXD     (uart_rxd),
    .RX_VALID(tx_fifo_valid),
    .RX_DATA (tx_fifo_data),
    .DIV     (uart_div),
    .PARITY  (uart_parity),
    .STOP2   (uart_stop2),
    .CFG_APPLY(cfg_apply),
    .TXD     (uart_txd),
    .TX_VALID(uart_rx_valid),
    .TX_DATA (uart_rx_data),
    .RX_READY(uart_tx_ready),
    .RX_IDLE (uart_rx_idle)
);

FIFO #(
    .RAM_W(8),
    .RAM_D(RX_FIFO_SIZE)
) rx_fifo (
    .clk     (clk),
    .reset   (rst),
    .write   (rx_fifo_write),
    .read    (rx_read),
    .data_in (uart_rx_data[7:0]),
    .data_out(rx_data),
    .valid   (rx_valid),
    .full    (),
    .empty   (rx_empty)
);

FIFO #(
    .RAM_W(8),
    .RAM_D(TX_FIFO_SIZE)
) tx_fifo (
    .clk     (clk),
    .reset   (rst),
    .write   (tx_write),
    .read    (tx_fifo_read),
    .data_in (tx_data),
    .data_out(tx_fifo_data),
    .valid   (tx_fifo_valid),
    .full    (tx_full),
    .empty   (tx_fifo_empty)
);

endmodule
