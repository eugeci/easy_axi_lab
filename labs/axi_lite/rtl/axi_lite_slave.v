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

    localparam s_idle=2'd0;
    localparam s_wait_w=2'd1;
    localparam s_wait_aw=2'd2;
    localparam s_resp=2'd3;

    reg [1:0] state;
    reg en;

    reg [3:0] awaddr_r;
    reg [31:0] wdata_r;
    reg [3:0] wstrb_r;

    integer i;
    always @(posedge aclk or negedge aresetn) begin
        if (!aresetn) begin
            for (i = 0; i < 16; i = i + 1) regs[i] <= 32'h0;
            state<=2'd0;
            awaddr_r<=4'd0;
            wdata_r<=32'd0;
            wstrb_r<=4'd0;
            en<=1'b0;
        end
        else begin
            // TODO: AW + W 都握手后，按 wstrb 写入 regs[idx]
            case (state)
                s_idle: if (awvalid && wvalid) begin
                            awaddr_r<=awaddr[5:2];
                            wdata_r<=wdata;
                            wstrb_r<=wstrb;
                            en<=1'b1;
                            state<=s_resp;
                        end
                        else if (awvalid) begin
                            awaddr_r<=awaddr[5:2];
                            state<=s_wait_w;
                        end
                        else if (wvalid) begin
                            wdata_r<=wdata;
                            wstrb_r<=wstrb;
                            state<=s_wait_aw;
                        end
                s_wait_w: if (wvalid)begin
                            wdata_r<=wdata;
                            wstrb_r<=wstrb;
                            en<=1'b1;
                            state<=s_resp;
                        end
                s_wait_aw: if(awvalid)begin
                            awaddr_r<=awaddr[5:2];
                            en<=1'b1;
                            state<=s_resp;
                        end
                s_resp: if (bready) begin
                            state<=s_idle;
                        end
                default: state<=s_idle;
            endcase
            if(en)begin
                en<=1'b0;
                if (wstrb_r[0]) regs[awaddr_r][7:0]<=wdata_r[7:0];    
                if (wstrb_r[1]) regs[awaddr_r][15:8]<=wdata_r[15:8];  
                if (wstrb_r[2]) regs[awaddr_r][23:16]<=wdata_r[23:16];
                if (wstrb_r[3]) regs[awaddr_r][31:24]<=wdata_r[31:24];
            end
        end
    end

    // TODO 1 : AW 通道，awready 握手并锁存 awaddr
    assign awready = (state==s_idle) || (state==s_wait_aw);

    // TODO 2 : W 通道，wready 握手并锁存 wdata 和 wstrb
    assign wready = (state==s_idle) || (state==s_wait_w);

    // TODO 3 : 写提交 + B 通道
    assign bvalid = (state==s_resp);
    assign bresp  = 2'b00;

    // TODO 4 : AR 通道，arready 握手并锁存 araddr
    reg [3:0] raddr_r;
    reg raddr_ok;

    assign arready=~raddr_ok;

    always @(posedge aclk or negedge aresetn) begin
        if (!aresetn) begin
            raddr_r<=4'd0;
            raddr_ok<=1'b0;
        end
        else begin
            if (arready && arvalid) begin
                raddr_r<=araddr[5:2];
                raddr_ok<=1'b1;
            end
            else if(rready && rvalid)begin
                raddr_ok<=1'b0;
            end
        end
    end

    // TODO 5 : R 通道
    assign rvalid = raddr_ok;
    assign rdata  = regs[raddr_r];
    assign rresp  = 2'b00;

endmodule
