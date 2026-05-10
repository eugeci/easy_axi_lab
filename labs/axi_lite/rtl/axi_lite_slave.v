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

    // write channel state
    reg        aw_latched;
    reg [31:0] awaddr_latched;
    reg        w_latched;
    reg [31:0] wdata_latched;
    reg [3:0]  wstrb_latched;
    reg        bvalid_reg;

    // read channel state
    reg        ar_latched;
    reg [31:0] araddr_latched;
    reg        rvalid_reg;
    reg [31:0] rdata_reg;

    assign awready = !aw_latched && !bvalid_reg;
    assign wready  = !w_latched  && !bvalid_reg;
    assign bvalid  = bvalid_reg;
    assign bresp   = 2'b00;

    assign arready = !ar_latched && !rvalid_reg;
    assign rvalid  = rvalid_reg;
    assign rdata   = rdata_reg;
    assign rresp   = 2'b00;

    integer i;
    always @(posedge aclk) begin
        if (!aresetn) begin
            for (i = 0; i < 16; i = i + 1) regs[i] <= 32'h0;
            aw_latched <= 0;
            w_latched  <= 0;
            bvalid_reg <= 0;
            ar_latched <= 0;
            rvalid_reg <= 0;
        end else begin
            // AW channel
            if (awvalid && awready) begin
                awaddr_latched <= awaddr;
                aw_latched <= 1;
            end

            // W channel
            if (wvalid && wready) begin
                wdata_latched <= wdata;
                wstrb_latched <= wstrb;
                w_latched <= 1;
            end

            // write commit
            if (aw_latched && w_latched) begin
                if (wstrb_latched[0]) regs[awaddr_latched[5:2]][ 7: 0] <= wdata_latched[ 7: 0];
                if (wstrb_latched[1]) regs[awaddr_latched[5:2]][15: 8] <= wdata_latched[15: 8];
                if (wstrb_latched[2]) regs[awaddr_latched[5:2]][23:16] <= wdata_latched[23:16];
                if (wstrb_latched[3]) regs[awaddr_latched[5:2]][31:24] <= wdata_latched[31:24];
                aw_latched <= 0;
                w_latched  <= 0;
                bvalid_reg <= 1;
            end

            // B handshake
            if (bvalid_reg && bready) begin
                bvalid_reg <= 0;
            end

            // AR channel
            if (arvalid && arready) begin
                araddr_latched <= araddr;
                ar_latched <= 1;
            end

            // R: read and assert
            if (ar_latched && !rvalid_reg) begin
                rdata_reg  <= regs[araddr_latched[5:2]];
                rvalid_reg <= 1;
            end

            // R handshake
            if (rvalid_reg && rready) begin
                rvalid_reg <= 0;
                ar_latched <= 0;
            end
        end
    end

endmodule
