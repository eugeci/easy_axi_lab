`timescale 1ns/1ps

module sync_fifo #(
    parameter DATA_WIDTH = 32,
    parameter DEPTH      = 8
) (
    input  wire                         clk                        ,
    input  wire                         rstn                       ,

    input  wire                         in_valid                   ,
    output wire                         in_ready                   ,
    input  wire        [DATA_WIDTH-1: 0]in_data                    ,

    output wire                         out_valid                  ,
    input  wire                         out_ready                  ,
    output wire        [DATA_WIDTH-1: 0]out_data                    
);

    localparam ADDR_W = (DEPTH <= 1) ? 1 : $clog2(DEPTH);

    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    // TODO 1 : 读写指针，建议用 ADDR_W+1 位，最高位区分空满
    reg [ADDR_W:0]wptr ;
    reg [ADDR_W:0]rptr ;
    
    // TODO 2 : empty / full
    wire empty=(wptr==rptr);
    wire full=(wptr[ADDR_W]!=rptr[ADDR_W]) && (wptr[ADDR_W-1:0]==rptr[ADDR_W-1:0]);

    // TODO 3 : 握手输出信号
    wire pop = out_valid && out_ready;
    assign in_ready  = ~full || pop;
    assign out_valid = ~empty;
    assign out_data  = mem[rptr[ADDR_W-1:0]];

    // TODO 4 : 时序逻辑，写握手存数据并更新读写指针
    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            wptr<=0;
            rptr<=0;
        end
        else begin
            if(in_valid && in_ready)begin
                mem[wptr[ADDR_W-1:0]]<=in_data;
                wptr<=wptr+1'b1;
            end
            if(out_valid && out_ready)begin
                rptr<=rptr+1'b1;
            end
        end
    end
endmodule
