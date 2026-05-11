// AXI4-Lite Slave - 16x32bit 寄存器，在 TODO 处填入实现

`timescale 1ns/1ps

module axi_lite_slave (
    input  wire        aclk,
    input  wire        aresetn,

    // AW
    input  wire        awvalid,
    output wire        awready,
    input  wire [31:0] awaddr,
    input  wire [2:0]  awprot,

    // W
    input  wire        wvalid,
    output wire        wready,
    input  wire [31:0] wdata,
    input  wire [3:0]  wstrb,

    // B
    output wire        bvalid,
    input  wire        bready,
    output wire [1:0]  bresp,

    // AR
    input  wire        arvalid,
    output wire        arready,
    input  wire [31:0] araddr,
    input  wire [2:0]  arprot,

    // R
    output wire        rvalid,
    input  wire        rready,
    output wire [31:0] rdata,
    output wire [1:0]  rresp
);

    reg [31:0] regs [0:15];

    reg        aw_seen;
    reg [31:0] awaddr_q;
    reg        w_seen;
    reg [31:0] wdata_q;
    reg [3:0]  wstrb_q;
    reg        bvalid_q;
    reg        rvalid_q;
    reg [31:0] rdata_q;

    wire aw_fire = awvalid && awready;
    wire w_fire  = wvalid  && wready;
    wire b_fire  = bvalid  && bready;
    wire ar_fire = arvalid && arready;
    wire r_fire  = rvalid  && rready;

    wire        wr_commit = (aw_seen || aw_fire) && (w_seen || w_fire) && !bvalid_q;
    wire [31:0] wr_addr   = aw_fire ? awaddr : awaddr_q;
    wire [31:0] wr_data   = w_fire  ? wdata  : wdata_q;
    wire [3:0]  wr_strb   = w_fire  ? wstrb  : wstrb_q;
    wire [3:0]  wr_idx    = wr_addr[5:2];

    integer i;
    always @(posedge aclk) begin
        if (!aresetn) begin
            aw_seen  <= 1'b0;
            awaddr_q <= 32'h0;
            w_seen   <= 1'b0;
            wdata_q  <= 32'h0;
            wstrb_q  <= 4'h0;
            bvalid_q <= 1'b0;
            rvalid_q <= 1'b0;
            rdata_q  <= 32'h0;
            for (i = 0; i < 16; i = i + 1) regs[i] <= 32'h0;
        end else begin
            if (aw_fire) begin
                aw_seen  <= 1'b1;
                awaddr_q <= awaddr;
            end

            if (w_fire) begin
                w_seen  <= 1'b1;
                wdata_q <= wdata;
                wstrb_q <= wstrb;
            end

            if (wr_commit) begin
                if (wr_strb[0]) regs[wr_idx][ 7: 0] <= wr_data[ 7: 0];
                if (wr_strb[1]) regs[wr_idx][15: 8] <= wr_data[15: 8];
                if (wr_strb[2]) regs[wr_idx][23:16] <= wr_data[23:16];
                if (wr_strb[3]) regs[wr_idx][31:24] <= wr_data[31:24];
                aw_seen  <= 1'b0;
                w_seen   <= 1'b0;
                bvalid_q <= 1'b1;
            end else if (b_fire) begin
                bvalid_q <= 1'b0;
            end

            if (ar_fire) begin
                rvalid_q <= 1'b1;
                rdata_q  <= regs[araddr[5:2]];
            end else if (r_fire) begin
                rvalid_q <= 1'b0;
            end
        end
    end

    assign awready = !aw_seen && !bvalid_q;

    assign wready = !w_seen && !bvalid_q;

    assign bvalid = bvalid_q;
    assign bresp  = 2'b00;

    assign arready = !rvalid_q;

    assign rvalid = rvalid_q;
    assign rdata  = rdata_q;
    assign rresp  = 2'b00;

endmodule
