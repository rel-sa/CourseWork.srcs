module mem_bus #(
    parameter WORD_SIZE = 32  ,
    parameter  MEM_SIZE = 1024
)(
    input         clk,
    input         rst,
    input         bus_valid,
    input         bus_write,
    input  [ 9:0] bus_addr,
    input  [31:0] bus_wdata,
    output        bus_ready,
    output [31:0] bus_rdata
);

reg  read_pending;


wire mem_re;
wire mem_we;

assign mem_re = bus_valid & ~bus_write & ~rst & ~read_pending;
assign mem_we = bus_valid &  bus_write & ~rst ;

assign bus_ready = bus_valid & ~rst & (bus_write | read_pending);

always @(posedge clk)
if (rst)
    read_pending <= 1'b0;
else
    read_pending <= mem_re;
    
    
sdp #(
    .RAM_W    (WORD_SIZE), // размер слова
    .RAM_D    (MEM_SIZE),  // размер памяти (в кол-ве слов)
    .INIT_ZERO(1)
) MEM (
    .clk  (clk),
    .addra(bus_addr), 
    .addrb(bus_addr),
    .dina (bus_wdata),
    .wea  (mem_we),
    .enb  (mem_re),
    .doutb(bus_rdata)
);
endmodule
