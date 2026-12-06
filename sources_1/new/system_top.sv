module system_top #(
    parameter  IS_DOUBLE      = 1,
    parameter  PROG_INIT_FILE = "calc_program.mem",
    parameter  FIFO_SIZE      = 8,
    
    localparam DATA_W         = IS_DOUBLE ? 64 : 32,
    localparam FPU_COUNT_W    = $clog2(2*FIFO_SIZE + 3)
)(
    input  clk,
    input  fpu_clk,
    input  SYS_NRST,
    input  uart_rxd,
    output uart_txd
);

wire                rst;
wire                fpu_rst;

wire                bus_valid;
wire                bus_write;
wire                bus_ready;
wire [        10:0] bus_addr;
wire [        31:0] bus_wdata;
wire [        31:0] bus_rdata;

wire                mem_ready;
wire [        31:0] mem_rdata;

wire                mmio_ready;
wire [        31:0] mmio_rdata;

wire [         7:0] rx_data;
wire                rx_read;
wire                rx_empty;
wire                rx_valid;
wire                calc_rx_read;
wire                calc_rx_valid;

wire                programming;
wire                cpu_reset;
wire [         9:0] prog_addr;
wire [        31:0] prog_data;
wire                prog_we;

wire                prog_rx_read;
wire                prog_rx_valid;
wire                prog_cmd_valid;
wire                prog_cmd_ready;
wire [         1:0] prog_cmd_op;
wire [         9:0] prog_cmd_addr;
wire [        31:0] prog_cmd_data;

wire                tx_write;
wire [         7:0] tx_data;
wire                tx_full;

wire                calc_tx_write;
wire [         7:0] calc_tx_data;
wire                calc_tx_full;
wire                prog_tx_req;
wire                prog_tx_write;
wire [         7:0] prog_tx_data;
wire                prog_tx_full;

wire                prog_rsp_send;
wire                prog_rsp_ok;
wire                prog_rsp_ready;

wire                cfg_rx_read;
wire                cfg_rx_valid;
wire                cfg_rx_flush;
wire                cfg_cmd_valid;
wire                cfg_cmd_ready;
wire                cfg_cmd_ok;
wire [        15:0] cfg_cmd_div;
wire [         1:0] cfg_cmd_parity;
wire                cfg_cmd_stop2;

wire                cfg_tx_req;
wire                cfg_tx_write;
wire [         7:0] cfg_tx_data;
wire                cfg_tx_full;

wire                cfg_ready;
wire                cfg_valid;
wire [        15:0] cfg_div;
wire [         1:0] cfg_parity;
wire                cfg_stop2;

wire                cmd_valid;
wire                cmd_ready;
wire [DATA_W - 1:0] cmd_op1;
wire [DATA_W - 1:0] cmd_op2;

wire                req_full;
wire                req_read;
wire                req_write;
wire                req_empty;
wire                req_valid;
wire [DATA_W - 1:0] req_op1;
wire [DATA_W - 1:0] req_op2;

wire                resp_read;
wire                resp_empty;
wire                resp_valid;
wire                resp_write;
wire                resp_full;

wire [DATA_W - 1:0] resp_result;
wire [         4:0] resp_exceptions;

wire [DATA_W - 1:0] result;
wire [         4:0] exceptions;

wire                fpu_req_write;
wire                fpu_resp_read;

wire [DATA_W - 1:0] bridge_op1;
wire [DATA_W - 1:0] bridge_op2;
wire [DATA_W - 1:0] mmio_resp_result;
wire [         4:0] mmio_resp_exceptions;

wire                bridge_req_ready;
wire                bridge_resp_valid;

wire                fpu_run;
wire                fpu_busy;
wire                fpu_valid;
wire [DATA_W - 1:0] fpu_op1;
wire [DATA_W - 1:0] fpu_op2;
wire [DATA_W - 1:0] fpu_result;
wire [         4:0] fpu_exceptions;

wire                fpu_req_empty;
wire                fpu_req_full;
wire                fpu_req_valid;
wire [DATA_W - 1:0] fpu_req_op1;
wire [DATA_W - 1:0] fpu_req_op2;
wire                fpu_req_read;

wire                fpu_resp_empty;
wire                fpu_resp_full;
wire                fpu_resp_valid;
wire [DATA_W - 1:0] fpu_resp_result;
wire [         4:0] fpu_resp_exceptions;

wire                fpu_idle_sys;

reg  [FPU_COUNT_W - 1:0] fpu_pending;

assign cmd_ready   = programming | ~req_full;

assign req_write   = cmd_valid & cmd_ready & ~programming;

assign bus_ready   = bus_addr[10] ? mmio_ready : mem_ready;
assign bus_rdata   = bus_addr[10] ? mmio_rdata : mem_rdata;

assign fpu_idle_sys = (fpu_pending == 0) & ~fpu_req_write;

always @(posedge clk)
if (rst)
    fpu_pending <= {FPU_COUNT_W{1'b0}};
else if (fpu_req_write  & ~fpu_resp_valid )
    fpu_pending <= fpu_pending + 1'b1;
else if (fpu_resp_valid & ~fpu_req_write  & (fpu_pending != 0))
    fpu_pending <= fpu_pending - 1'b1;

FR_RST_SYNC rst_sync (
    .CLK     (clk),
    .SYS_NRST(SYS_NRST),
    .RST     (rst)
);

FR_RST_SYNC fpu_rst_sync (
    .CLK     (fpu_clk),
    .SYS_NRST(SYS_NRST),
    .RST     (fpu_rst)
);

proc_top #(
    .PROG_INIT_FILE(PROG_INIT_FILE)
) cpu (
    .clk      (clk),
    .reset    (cpu_reset),
    .prog_addr(prog_addr),
    .prog_data(prog_data),
    .prog_we  (prog_we),
    .bus_valid(bus_valid),
    .bus_write(bus_write),
    .bus_addr (bus_addr),
    .bus_wdata(bus_wdata),
    .bus_ready(bus_ready),
    .bus_rdata(bus_rdata)
);

mem_bus mem (
    .clk      (clk),
    .rst      (rst),
    .bus_valid(bus_valid & ~bus_addr[10]),
    .bus_write(bus_write),
    .bus_addr (bus_addr[9:0]),
    .bus_wdata(bus_wdata),
    .bus_ready(mem_ready),
    .bus_rdata(mem_rdata)
);

mmio #(
    .IS_DOUBLE(IS_DOUBLE)
) mmio (
    .clk                (clk),
    .rst                (rst),
    .bus_valid          (bus_valid & bus_addr[10]),
    .bus_write          (bus_write),
    .bus_addr           (bus_addr),
    .bus_wdata          (bus_wdata),
    .bus_ready          (mmio_ready),
    .bus_rdata          (mmio_rdata),
    .req_empty          (req_empty),
    .req_valid          (req_valid),
    .req_op1            (req_op1),
    .req_op2            (req_op2),
    .req_read           (req_read),
    .fpu_req_full       (fpu_req_full),
    .fpu_req_write      (fpu_req_write),
    .bridge_op1         (bridge_op1),
    .bridge_op2         (bridge_op2),
    .fpu_resp_empty     (fpu_resp_empty),
    .fpu_resp_valid     (fpu_resp_valid),
    .fpu_resp_result    (fpu_resp_result),
    .fpu_resp_exceptions(fpu_resp_exceptions),
    .fpu_resp_read      (fpu_resp_read),
    .resp_full          (resp_full),
    .resp_write         (resp_write),
    .resp_result        (mmio_resp_result),
    .resp_exceptions    (mmio_resp_exceptions)
);

uart_buffered #(
    .DEFAULT_DIV(16'd814)
) uart_buffered (
    .clk     (clk),
    .rst     (rst),
    .uart_rxd(uart_rxd),
    .rx_read (rx_read),
    .tx_write(tx_write),
    .rx_data (rx_data),
    .tx_data (tx_data),
    .uart_txd(uart_txd),
    .rx_empty(rx_empty),
    .rx_valid(rx_valid),
    .tx_full   (tx_full),
    .cfg_valid (cfg_valid),
    .cfg_div   (cfg_div),
    .cfg_parity(cfg_parity),
    .cfg_stop2 (cfg_stop2),
    .cfg_ready (cfg_ready)
);  

uart_cmd_dispatch uart_cmd_dispatch (
    .clk          (clk),
    .rst          (rst),
    .rx_empty     (rx_empty),
    .rx_valid     (rx_valid),
    .rx_data      (rx_data),
    .calc_rx_read (calc_rx_read),
    .prog_rx_read (prog_rx_read),
    .cfg_rx_read  (cfg_rx_read),
    .cfg_rx_flush (cfg_rx_flush),
    .rx_read      (rx_read),
    .calc_rx_valid(calc_rx_valid),
    .prog_rx_valid(prog_rx_valid),
    .cfg_rx_valid (cfg_rx_valid)
);

cmd_rx #(
    .IS_DOUBLE(IS_DOUBLE)
) cmd_rx (
    .clk      (clk),
    .rst      (rst),
    .rx_empty (rx_empty),
    .rx_valid (calc_rx_valid),
    .rx_data  (rx_data),
    .cmd_ready(cmd_ready),
    .rx_read  (calc_rx_read),
    .cmd_valid(cmd_valid),
    .cmd_op1  (cmd_op1),
    .cmd_op2  (cmd_op2)
);

prog_rx prog_rx (
    .clk      (clk),
    .rst      (rst),
    .rx_empty (rx_empty),
    .rx_valid (prog_rx_valid),
    .rx_data  (rx_data),
    .cmd_ready(prog_cmd_ready),
    .rx_read  (prog_rx_read),
    .cmd_valid(prog_cmd_valid),
    .cmd_op   (prog_cmd_op),
    .cmd_addr (prog_cmd_addr),
    .cmd_data (prog_cmd_data)
);

prog_loader #(
    .FIFO_SIZE(FIFO_SIZE)
) prog_loader (
    .clk        (clk),
    .rst        (rst),
    .cmd_valid  (prog_cmd_valid),
    .cmd_ready  (prog_cmd_ready),
    .cmd_op     (prog_cmd_op),
    .cmd_addr   (prog_cmd_addr),
    .cmd_data   (prog_cmd_data),
    .calc_start (req_write),
    .calc_done  (resp_write),
    .fpu_idle   (fpu_idle_sys),
    .programming(programming),
    .cpu_reset  (cpu_reset),
    .prog_addr  (prog_addr),
    .prog_data  (prog_data),
    .prog_we    (prog_we),
    .rsp_ready  (prog_rsp_ready),
    .rsp_send   (prog_rsp_send),
    .rsp_ok     (prog_rsp_ok)
);

prog_tx prog_tx (
    .clk      (clk),
    .rst      (rst),
    .rsp_send (prog_rsp_send),
    .rsp_ok   (prog_rsp_ok),
    .rsp_ready(prog_rsp_ready),
    .tx_full  (prog_tx_full),
    .tx_req   (prog_tx_req),
    .tx_write (prog_tx_write),
    .tx_data  (prog_tx_data)
);

uart_cfg_rx #(
    .CLK_HZ(125_000_000)
) uart_cfg_rx (
    .clk       (clk),
    .rst       (rst),
    .rx_empty  (rx_empty),
    .rx_valid  (cfg_rx_valid),
    .rx_data   (rx_data),
    .rx_read   (cfg_rx_read),
    .cmd_valid (cfg_cmd_valid),
    .cmd_ready (cfg_cmd_ready),
    .cmd_ok    (cfg_cmd_ok),
    .cmd_div   (cfg_cmd_div),
    .cmd_parity(cfg_cmd_parity),
    .cmd_stop2 (cfg_cmd_stop2)
);

uart_cfg_ctrl uart_cfg_ctrl (
    .clk       (clk),
    .rst       (rst),
    .cmd_valid (cfg_cmd_valid),
    .cmd_ready (cfg_cmd_ready),
    .cmd_ok    (cfg_cmd_ok),
    .cmd_div   (cfg_cmd_div),
    .cmd_parity(cfg_cmd_parity),
    .cmd_stop2 (cfg_cmd_stop2),
    .tx_full   (cfg_tx_full),
    .tx_req    (cfg_tx_req),
    .tx_write  (cfg_tx_write),
    .tx_data   (cfg_tx_data),
    .rx_flush  (cfg_rx_flush),
    .cfg_ready (cfg_ready),
    .cfg_valid (cfg_valid),
    .cfg_div   (cfg_div),
    .cfg_parity(cfg_parity),
    .cfg_stop2 (cfg_stop2)
);

uart_tx_arbiter uart_tx_arbiter (
    .clk          (clk),
    .rst          (rst),
    .tx_full      (tx_full),
    .calc_tx_write(calc_tx_write),
    .calc_tx_data (calc_tx_data),
    .calc_tx_full (calc_tx_full),
    .prog_tx_req  (prog_tx_req),
    .prog_tx_write(prog_tx_write),
    .prog_tx_data (prog_tx_data),
    .prog_tx_full (prog_tx_full),
    .cfg_tx_req   (cfg_tx_req),
    .cfg_tx_write (cfg_tx_write),
    .cfg_tx_data  (cfg_tx_data),
    .cfg_tx_full  (cfg_tx_full),
    .tx_write     (tx_write),
    .tx_data      (tx_data)
);

FIFO #(
    .RAM_W(2*DATA_W),
    .RAM_D(FIFO_SIZE)
) req_fifo (
    .clk     (clk),
    .reset   (rst),
    .write   (req_write),
    .read    (req_read),
    .data_in ({cmd_op1, cmd_op2}),
    .data_out({req_op1, req_op2}),
    .valid   (req_valid),
    .full    (req_full),
    .empty   (req_empty)
);

cmd_tx #(
    .IS_DOUBLE(IS_DOUBLE)
) cmd_tx (
    .clk            (clk),           
    .rst            (rst),           
    .resp_empty     (resp_empty),    
    .resp_valid     (resp_valid),    
    .resp_result    (resp_result),   
    .resp_exceptions(resp_exceptions),
    .tx_full        (calc_tx_full),       
    .resp_read      (resp_read),     
    .tx_write       (calc_tx_write),      
    .tx_data        (calc_tx_data)      
);

FIFO #(
    .RAM_W(DATA_W + 5),
    .RAM_D(FIFO_SIZE)
) resp_fifo (
    .clk     (clk),
    .reset   (rst),
    .write   (resp_write),
    .read    (resp_read),
    .data_in ({mmio_resp_result, mmio_resp_exceptions}),
    .data_out({resp_result, resp_exceptions}),
    .valid   (resp_valid),
    .full    (resp_full),
    .empty   (resp_empty)
);

async_FIFO #(
    .WORD_SIZE(2*DATA_W),
    .FIFO_DEPTH(FIFO_SIZE)
) fpu_req_fifo (
    .write_reset (rst),
    .read_reset  (fpu_rst),
    .data_in     ({bridge_op1 , bridge_op2}),
    .clk_in_write(clk),
    .clk_in_read (fpu_clk),
    .write_enable(fpu_req_write),
    .read_enable (fpu_req_read),
    .data_out    ({fpu_req_op1, fpu_req_op2}),
    .valid_out   (fpu_req_valid),
    .empty       (fpu_req_empty),
    .full        (fpu_req_full)
);

async_FIFO #(
    .WORD_SIZE(DATA_W + 5),
    .FIFO_DEPTH(FIFO_SIZE)
) fpu_resp_fifo (
    .write_reset (fpu_rst),
    .read_reset  (rst),
    .data_in     ({result, exceptions}),
    .clk_in_write(fpu_clk),
    .clk_in_read (clk),
    .write_enable(bridge_resp_valid & ~fpu_resp_full),
    .read_enable (fpu_resp_read),
    .data_out    ({fpu_resp_result, fpu_resp_exceptions}),
    .valid_out   (fpu_resp_valid),
    .empty       (fpu_resp_empty),
    .full        (fpu_resp_full)
);

fpu_bridge #(
    .IS_DOUBLE(IS_DOUBLE)
) fpu_bridge (
    .clk            (fpu_clk),           
    .rst            (fpu_rst),
    .req_empty      (fpu_req_empty),        
    .req_valid      (fpu_req_valid),
    .operand1       (fpu_req_op1),
    .operand2       (fpu_req_op2),
    .fpu_busy       (fpu_busy),
    .fpu_valid      (fpu_valid),
    .fpu_result     (fpu_result),
    .fpu_exceptions (fpu_exceptions),
    .resp_ready     (~fpu_resp_full),
    .req_read       (fpu_req_read),
    .req_ready      (bridge_req_ready),
    .fpu_run        (fpu_run),
    .fpu_op1        (fpu_op1),
    .fpu_op2        (fpu_op2),
    .resp_valid     (bridge_resp_valid),
    .resp_result    (result),
    .resp_exceptions(exceptions)
);

generate
if (IS_DOUBLE) begin : gen_fpdiv_64_nrst
    fp_core_ip_0 div_64_nrst (
        .clk       (fpu_clk),
        .rst       (fpu_rst),
        .run       (fpu_run),
        .op1       (fpu_op1),
        .op2       (fpu_op2),
        .busy      (fpu_busy),
        .valid     (fpu_valid),
        .result    (fpu_result),
        .exceptions(fpu_exceptions)
    );
end else begin : gen_fpdiv_32_nrst
    fp_core_ip_1 div_32_nrst (
        .clk       (fpu_clk),
        .rst       (fpu_rst),
        .run       (fpu_run),
        .op1       (fpu_op1),
        .op2       (fpu_op2),
        .busy      (fpu_busy),
        .valid     (fpu_valid),
        .result    (fpu_result),
        .exceptions(fpu_exceptions)
    );
end
endgenerate 

endmodule
