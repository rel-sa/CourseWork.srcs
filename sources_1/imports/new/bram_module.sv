`timescale 1ns / 1ps

module sdp#(
    parameter RAM_W     = 15, // размер слова
    parameter RAM_D     = 25, // размер памяти (в кол-ве слов)
    parameter INIT_FILE = "",
    parameter INIT_ZERO = 0
)(
    input                        clk,
    input  [$clog2(RAM_D) - 1:0] addra, 
    input  [$clog2(RAM_D) - 1:0] addrb,
    input  [RAM_W         - 1:0] dina,
    input                        wea,
    input                        enb,
    output [RAM_W         - 1:0] doutb
);

(* ram_style = "block" *)
logic [RAM_W - 1:0] BRAM [0 : RAM_D - 1];

logic [RAM_W - 1:0] ram_data;

initial
    if (INIT_FILE != "")
        $readmemh(INIT_FILE, BRAM);
    else if (INIT_ZERO)
        for (int i = 0; i < RAM_D; i = i + 1)
            BRAM[i] = '0;

always_ff @(posedge clk)
begin
    if (wea)
        BRAM[addra] <= dina;
    if (enb)
        ram_data <= BRAM[addrb];
end

assign doutb = ram_data;

endmodule
