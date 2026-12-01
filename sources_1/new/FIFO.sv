module FIFO #(
    parameter RAM_W = 15, // размер слова
    parameter RAM_D = 25  // размер памяти (в кол-ве слов)
)(
    input                    clk,
    input                    reset,
    input                    write, 
    input                    read,
    input      [RAM_W - 1:0] data_in,
    output reg [RAM_W - 1:0] data_out,
    output reg               valid,
    output                   full, 
    output                   empty
);

localparam ADDR_W    = RAM_D > 1 ? $clog2(RAM_D) : 
                                               1 ;
localparam LAST_ADDR = RAM_D - 1;

(* ram_style = "block" *)
reg [RAM_W - 1:0] mem [0 : RAM_D - 1];

reg [ADDR_W - 1: 0] write_ptr;
reg [ADDR_W - 1: 0] read_ptr;
reg                 last_op;

wire wr_en;
wire rd_en;

assign wr_en = write & ~full  & ~reset;
assign rd_en = read  & ~empty & ~reset;

assign full  = (read_ptr == write_ptr) &  last_op ;
assign empty = (read_ptr == write_ptr) & ~last_op ;

always @(posedge clk)
if (wr_en)
    mem[write_ptr] <= data_in;

always @(posedge clk)
if (reset)
    data_out <= {RAM_W{1'b0}} ;
else if (rd_en)
    data_out <= mem[read_ptr] ;
        
always @(posedge clk)
if (reset)
    valid <= 1'b0  ;
else
    valid <= rd_en ;

always @(posedge clk)
if (reset) begin
    read_ptr  <= {ADDR_W{1'b0}} ;
    write_ptr <= {ADDR_W{1'b0}} ;
end else begin
    if (rd_en)
        read_ptr  <= (read_ptr == LAST_ADDR)  ? {ADDR_W{1'b0}}   :
                                                read_ptr + 1'b1  ;
    if (wr_en)
        write_ptr <= (write_ptr == LAST_ADDR) ? {ADDR_W{1'b0}}   :
                                                write_ptr + 1'b1 ;
end

always @(posedge clk)
if (reset)
    last_op <= 1'b0;
else
    last_op <= wr_en != rd_en ? wr_en   :
                                last_op ;
        
endmodule