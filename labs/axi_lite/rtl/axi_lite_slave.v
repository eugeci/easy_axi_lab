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

    // 写通道状态信号
    // AXI-Lite 的 AW 地址通道和 W 数据通道相互独立，可能不是同一拍到达
    // 这里分别缓存 AW 和 W，等两边都收到后再真正写寄存器
    reg        aw_latched;
    reg [31:0] awaddr_latched;
    reg        w_latched;
    reg [31:0] wdata_latched;
    reg [3:0]  wstrb_latched;
    reg        bvalid_reg;

    // 读通道状态信号
    // 收到 AR 地址后缓存地址，随后返回对应寄存器数据，并保持 RVALID 到 RREADY
    reg        ar_latched;
    reg [31:0] araddr_latched;
    reg        rvalid_reg;
    reg [31:0] rdata_reg;

    // 此处简化，一次只接受一笔未完成的写事务
    // 当已经缓存 AW、或写响应 BVALID 还没被接收时，暂时不再接收新的 AW
    assign awready = !aw_latched && !bvalid_reg;
    // 已经缓存 W、或还有写响应未完成时，不再接收新的 W
    assign wready  = !w_latched  && !bvalid_reg;
    assign bvalid  = bvalid_reg;
    assign bresp   = 2'b00;

    // 简化，一次只接受一笔未完成的读事务
    // RVALID 还没完成握手时，不再接收新的 AR
    assign arready = !ar_latched && !rvalid_reg;
    assign rvalid  = rvalid_reg;
    assign rdata   = rdata_reg;
    assign rresp   = 2'b00;

    wire [3:0]  wr_idx;
    wire [3:0]  rd_idx;
    wire [31:0] wstrb_mask;
    wire [31:0] merged_wdata;
    wire        write_commit;
    wire        read_start;

    assign wr_idx = awaddr_latched[5:2];
    assign rd_idx = araddr_latched[5:2];
    assign wstrb_mask = {
        {8{wstrb_latched[3]}},
        {8{wstrb_latched[2]}},
        {8{wstrb_latched[1]}},
        {8{wstrb_latched[0]}}
    };
    assign merged_wdata = (regs[wr_idx] & ~wstrb_mask) | (wdata_latched & wstrb_mask);

    assign write_commit = aw_latched && w_latched;
    assign read_start   = ar_latched && !rvalid_reg;

    integer i;

    // 数据存储
    always @(posedge aclk) begin
        if (!aresetn) begin
            for (i = 0; i < 16; i = i + 1) regs[i] <= 32'h0;  //此处复位并非必要
        end else if (write_commit) begin
            regs[wr_idx] <= merged_wdata;
        end
    end

    // AW 地址缓存
    always @(posedge aclk) begin
        if (!aresetn) begin
            aw_latched     <= 0;
            awaddr_latched <= 32'h0;
        end else if (write_commit) begin
            aw_latched <= 0;
        end else if (awvalid && awready) begin
            awaddr_latched <= awaddr;
            aw_latched <= 1;
        end
    end

    // W 数据缓存
    always @(posedge aclk) begin
        if (!aresetn) begin
            w_latched      <= 0;
            wdata_latched <= 32'h0;
            wstrb_latched <= 4'h0;
        end else if (write_commit) begin
            w_latched <= 0;
        end else if (wvalid && wready) begin
            wdata_latched <= wdata;
            wstrb_latched <= wstrb;
            w_latched <= 1;
        end
    end

    // B 写响应
    always @(posedge aclk) begin
        if (!aresetn) begin
            bvalid_reg <= 0;
        end else if (write_commit) begin
            bvalid_reg <= 1;
        end else if (bvalid && bready) begin
            bvalid_reg <= 0;
        end
    end

    // AR 地址缓存
    always @(posedge aclk) begin
        if (!aresetn) begin
            ar_latched     <= 0;
            araddr_latched <= 32'h0;
        end else if (rvalid && rready) begin
            ar_latched <= 0;
        end else if (arvalid && arready) begin
            araddr_latched <= araddr;
            ar_latched <= 1;
        end
    end

    // R 读响应
    always @(posedge aclk) begin
        if (!aresetn) begin
            rvalid_reg <= 0;
            rdata_reg  <= 32'h0;
        end else if (read_start) begin
            rdata_reg  <= regs[rd_idx];
            rvalid_reg <= 1;
        end else if (rvalid && rready) begin
            rvalid_reg <= 0;
        end
    end

endmodule
