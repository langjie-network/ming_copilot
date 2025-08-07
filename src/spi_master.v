// spi_master.v
// 可复用的SPI主控模块，支持8~32位数据传输
module spi_master #(
    parameter DATA_WIDTH = 24,      // 数据宽度，AD7175为24位数据
    parameter CLK_DIV = 25          // 分频系数，主频/2/CLK_DIV=SPI时钟
) (
    input                clk,       // 系统时钟
    input                rst_n,     // 低有效复位
    input                start,     // 启动传输
    input  [DATA_WIDTH-1:0] mosi_data, // 要发送的数据
    output [DATA_WIDTH-1:0] miso_data, // 接收到的数据
    output               done,      // 传输完成
    // SPI接口
    output reg           sclk,
    output reg           cs,
    output reg           mosi,
    input                miso
);

    reg [$clog2(DATA_WIDTH):0] cnt;
    reg [DATA_WIDTH-1:0] shift_in, shift_out;
    reg [7:0] clk_cnt;
    reg busy, done_r;

    assign miso_data = shift_in;
    assign done = done_r;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sclk <= 0;
            cs <= 1;
            mosi <= 0;
            cnt <= 0;
            shift_in <= 0;
            shift_out <= 0;
            clk_cnt <= 0;
            busy <= 0;
            done_r <= 0;
        end else begin
            done_r <= 0;
            if (!busy) begin
                sclk <= 0;
                cs <= 1;
                if (start) begin
                    busy <= 1;
                    cs <= 0;
                    cnt <= DATA_WIDTH;
                    shift_out <= mosi_data;
                    clk_cnt <= 0;
                end
            end else begin
                cs <= 0;
                // 分频产生SPI时钟
                if (clk_cnt == CLK_DIV-1) begin
                    sclk <= ~sclk;
                    clk_cnt <= 0;
                    if (sclk == 0) begin
                        // 下降沿输出数据
                        mosi <= shift_out[DATA_WIDTH-1];
                        shift_out <= {shift_out[DATA_WIDTH-2:0], 1'b0};
                    end else begin
                        // 上升沿采集数据
                        shift_in <= {shift_in[DATA_WIDTH-2:0], miso};
                        cnt <= cnt - 1;
                        if (cnt == 1) begin
                            busy <= 0;
                            cs <= 1;
                            done_r <= 1;
                        end
                    end
                end else begin
                    clk_cnt <= clk_cnt + 1;
                end
            end
        end
    end

endmodule