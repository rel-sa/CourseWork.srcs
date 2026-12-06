module async_FIFO #(
    parameter  WORD_SIZE  = 8,
    parameter  FIFO_DEPTH = 8
) (
    input                         write_reset,
    input                         read_reset,
    input       [WORD_SIZE-1:0]   data_in,
    input                         clk_in_write,
    input                         clk_in_read,
    input                         write_enable,
    input                         read_enable,
    output reg  [WORD_SIZE-1:0]   data_out,
    output reg                    valid_out,
    output reg                    empty,
    output reg                    full
);

    localparam  ADDR_WIDTH = (FIFO_DEPTH > 1) ? $clog2(FIFO_DEPTH) : 1;
    localparam  PTR_WIDTH  = ADDR_WIDTH + 1;
    localparam [PTR_WIDTH-1:0] FULL_MASK =
        {2'b11, {(ADDR_WIDTH-1){1'b0}}};

    (* ram_style = "block" *)
    reg [WORD_SIZE-1:0] mem [0:FIFO_DEPTH-1];

    reg [PTR_WIDTH-1:0] write_pointer, read_pointer;
    reg [PTR_WIDTH-1:0] write_gray, read_gray;
    
    (* ASYNC_REG = "TRUE" *)
    reg [PTR_WIDTH-1:0] read_gray_sync1;
    
    (* ASYNC_REG = "TRUE" *)
    reg [PTR_WIDTH-1:0] read_gray_sync2;
    
    (* ASYNC_REG = "TRUE" *)
    reg [PTR_WIDTH-1:0] write_gray_sync1;
    
    (* ASYNC_REG = "TRUE" *)
    reg [PTR_WIDTH-1:0] write_gray_sync2;

    always @(posedge clk_in_write) begin
        if (write_reset) begin
            read_gray_sync1 <= {PTR_WIDTH{1'b0}};
            read_gray_sync2 <= {PTR_WIDTH{1'b0}};
        end else begin
            read_gray_sync1 <= read_gray;
            read_gray_sync2 <= read_gray_sync1;
        end
    end

    always @(posedge clk_in_read) begin
        if (read_reset) begin
            write_gray_sync1 <= {PTR_WIDTH{1'b0}};
            write_gray_sync2 <= {PTR_WIDTH{1'b0}};
        end else begin
            write_gray_sync1 <= write_gray;
            write_gray_sync2 <= write_gray_sync1;
        end
    end

    wire write_condition = !write_reset && write_enable && !full ;
    wire read_condition  = !read_reset  && read_enable  && !empty;

    wire [PTR_WIDTH-1:0] write_pointer_next =
        write_pointer + {{(PTR_WIDTH-1){1'b0}}, write_condition};
    wire [PTR_WIDTH-1:0] read_pointer_next =
        read_pointer + {{(PTR_WIDTH-1){1'b0}}, read_condition};

    wire [PTR_WIDTH-1:0] write_gray_next =
        (write_pointer_next >> 1) ^ write_pointer_next;
    wire [PTR_WIDTH-1:0] read_gray_next =
        (read_pointer_next >> 1) ^ read_pointer_next;

    wire full_next  = (write_gray_next == (read_gray_sync2 ^ FULL_MASK));
    wire empty_next = (read_gray_next == write_gray_sync2);

    always @(posedge clk_in_write)
        if (write_condition)
            mem[write_pointer[ADDR_WIDTH-1:0]] <= data_in;

    always @(posedge clk_in_write) begin
        if (write_reset) begin
            write_pointer <= {PTR_WIDTH{1'b0}};
            write_gray    <= {PTR_WIDTH{1'b0}};
            full          <= 1'b0;
        end else begin
            write_pointer <= write_pointer_next;
            write_gray    <= write_gray_next;
            full          <= full_next;
        end
    end

    always @(posedge clk_in_read) begin
        if (read_reset) begin
            read_pointer <= {PTR_WIDTH{1'b0}};
            read_gray    <= {PTR_WIDTH{1'b0}};
            empty        <= 1'b1;
            data_out     <= {WORD_SIZE{1'b0}};
            valid_out    <= 1'b0;
        end else begin
            read_pointer <= read_pointer_next;
            read_gray    <= read_gray_next;
            empty        <= empty_next;
            valid_out    <= read_condition;
            if (read_condition)
                data_out <= mem[read_pointer[ADDR_WIDTH-1:0]];
        end
    end

endmodule