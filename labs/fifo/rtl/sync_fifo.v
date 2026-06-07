`timescale 1ns/1ps

module sync_fifo #(
    parameter DATA_WIDTH = 32,
    parameter DEPTH      = 8
) (
    input  wire                  clk,
    input  wire                  rstn,

    input  wire                  in_valid,
    output wire                  in_ready,
    input  wire [DATA_WIDTH-1:0] in_data,

    output wire                  out_valid,
    input  wire                  out_ready,
    output wire [DATA_WIDTH-1:0] out_data
);

    localparam ADDR_W = (DEPTH <= 1) ? 1 : $clog2(DEPTH);

    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];
    reg [ADDR_W:0] wptr;
    reg [ADDR_W:0] rptr;

    wire empty = (wptr == rptr);
    wire full  = (wptr[ADDR_W] != rptr[ADDR_W]) &&
                 (wptr[ADDR_W-1:0] == rptr[ADDR_W-1:0]);

    wire pop  = out_valid && out_ready;
    wire push = in_valid && in_ready;

    // A simultaneous pop frees one entry, so a full FIFO can accept a push.
    assign in_ready  = !full || pop;
    assign out_valid = !empty;
    assign out_data  = mem[rptr[ADDR_W-1:0]];

    integer i;
    always @(posedge clk) begin
        if (!rstn) begin
            wptr <= {(ADDR_W + 1){1'b0}};
            rptr <= {(ADDR_W + 1){1'b0}};
            for (i = 0; i < DEPTH; i = i + 1)
                mem[i] <= {DATA_WIDTH{1'b0}};
        end else begin
            if (push) begin
                mem[wptr[ADDR_W-1:0]] <= in_data;
                wptr <= wptr + 1'b1;
            end

            if (pop)
                rptr <= rptr + 1'b1;
        end
    end

endmodule
