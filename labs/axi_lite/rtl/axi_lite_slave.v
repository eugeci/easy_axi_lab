`timescale 1ns/1ps

module axi_lite_slave (
    input  wire        aclk,
    input  wire        aresetn,

    input  wire        awvalid,
    output wire        awready,
    input  wire [31:0] awaddr,
    input  wire [2:0]  awprot,

    input  wire        wvalid,
    output wire        wready,
    input  wire [31:0] wdata,
    input  wire [3:0]  wstrb,

    output wire        bvalid,
    input  wire        bready,
    output wire [1:0]  bresp,

    input  wire        arvalid,
    output wire        arready,
    input  wire [31:0] araddr,
    input  wire [2:0]  arprot,

    output wire        rvalid,
    input  wire        rready,
    output wire [31:0] rdata,
    output wire [1:0]  rresp
);

    reg [31:0] regs [0:15];

    reg        aw_pending;
    reg [31:0] awaddr_reg;
    reg        w_pending;
    reg [31:0] wdata_reg;
    reg [3:0]  wstrb_reg;
    reg        bvalid_reg;

    reg        rvalid_reg;
    reg [31:0] rdata_reg;

    wire aw_fire = awvalid && awready;
    wire w_fire  = wvalid && wready;
    wire ar_fire = arvalid && arready;

    wire have_aw = aw_pending || aw_fire;
    wire have_w  = w_pending || w_fire;
    wire write_commit = !bvalid_reg && have_aw && have_w;

    wire [31:0] write_addr = aw_pending ? awaddr_reg : awaddr;
    wire [31:0] write_data = w_pending  ? wdata_reg  : wdata;
    wire [3:0]  write_strb = w_pending  ? wstrb_reg  : wstrb;
    wire [3:0]  write_idx  = write_addr[5:2];

    // Only one write response and one read response may be outstanding.
    assign awready = !aw_pending && !bvalid_reg;
    assign wready  = !w_pending  && !bvalid_reg;
    assign bvalid  = bvalid_reg;
    assign bresp   = 2'b00;

    assign arready = !rvalid_reg;
    assign rvalid  = rvalid_reg;
    assign rdata   = rdata_reg;
    assign rresp   = 2'b00;

    integer i;
    always @(posedge aclk) begin
        if (!aresetn) begin
            aw_pending <= 1'b0;
            awaddr_reg <= 32'h0;
            w_pending  <= 1'b0;
            wdata_reg  <= 32'h0;
            wstrb_reg  <= 4'h0;
            bvalid_reg <= 1'b0;

            rvalid_reg <= 1'b0;
            rdata_reg  <= 32'h0;

            for (i = 0; i < 16; i = i + 1)
                regs[i] <= 32'h0;
        end else begin
            if (bvalid_reg && bready)
                bvalid_reg <= 1'b0;

            if (aw_fire) begin
                aw_pending <= 1'b1;
                awaddr_reg <= awaddr;
            end

            if (w_fire) begin
                w_pending <= 1'b1;
                wdata_reg <= wdata;
                wstrb_reg <= wstrb;
            end

            // AW and W are independent; commit only after both are available.
            if (write_commit) begin
                if (write_strb[0]) regs[write_idx][ 7: 0] <= write_data[ 7: 0];
                if (write_strb[1]) regs[write_idx][15: 8] <= write_data[15: 8];
                if (write_strb[2]) regs[write_idx][23:16] <= write_data[23:16];
                if (write_strb[3]) regs[write_idx][31:24] <= write_data[31:24];
                aw_pending <= 1'b0;
                w_pending  <= 1'b0;
                bvalid_reg <= 1'b1;
            end

            if (rvalid_reg && rready)
                rvalid_reg <= 1'b0;

            if (ar_fire) begin
                rdata_reg  <= regs[araddr[5:2]];
                rvalid_reg <= 1'b1;
            end
        end
    end

    // Protection attributes are intentionally unused in this teaching slave.
    wire unused_prot = &{1'b0, awprot, arprot};

endmodule
