module fifo #(
parameter DATA_WIDTH = 8,
parameter DEPTH = 16
) (
    input  logic       clk,
    input  logic       rst_n,
    input  logic       wr_en,
    input  logic       rd_en,
    input  logic [7:0] wr_data,
    output logic       full,
    output logic       empty,
    output logic [7:0] rd_data

);

localparam ADDR_WIDTH = $clog2(DEPTH);

reg [DATA_WIDTH-1 :0] mem [DEPTH-1];

reg [ADDR_WIDTH: 0] wr_ptr;
reg [ADDR_WIDTH: 0] rd_ptr;

logic push;
logic pop;

assign push = wr_en && !full;
assign pop = rd_en && !empty;

assign empty = (wr_ptr == rd_ptr);
assign full = (wr_ptr[ADDR_WIDTH] != rd_ptr[ADDR_WIDTH]) && (wr_ptr[ADDR_WIDTH - 1 : 0] == rd_ptr[ADDR_WIDTH - 1 : 0]);

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin 
        wr_ptr   <= '0;
        rd_ptr   <= '0;
        rd_data  <= '0; 
    end
    else begin 
        if (push)begin
            mem [wr_ptr[ADDR_WIDTH-1:0]]   <= wr_data;
            wr_ptr                         <= wr_ptr + 1'b1;
        end else if (pop) begin
            rd_data <= mem[rd_ptr[ADDR_WIDTH-1:0]];
            rd_ptr  <= rd_ptr + 1'b1;
        end 
    end
end 

endmodule
