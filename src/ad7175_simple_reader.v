// ad7175_simple_reader.v
// 用于通过SPI读取AD7175-2BRUZ的24位电压数据
module ad7175_simple_reader (
    input         clk,
    input         rst_n,
    input         start,            // 采样启动信号
    output [23:0] data_out,         // 采样结果
    output        data_valid,       // 数据有效
    // SPI接口
    output        spi_sclk,
    output        spi_cs,
    output        spi_mosi,
    input         spi_miso
);

    // AD7175读数据寄存器命令，详见数据手册
    // 0x44表示读DATA寄存器（寄存器地址0x04），无多字节命令
    localparam CMD_WIDTH = 8;
    localparam DATA_WIDTH = 24;
    localparam TOTAL_WIDTH = CMD_WIDTH + DATA_WIDTH;

    reg [1:0] state;
    localparam S_IDLE = 0, S_SEND_CMD = 1, S_GET_DATA = 2, S_DONE = 3;

    reg spi_start;
    reg [TOTAL_WIDTH-1:0] spi_data_out;
    wire [TOTAL_WIDTH-1:0] spi_data_in;
    wire spi_done;

    // 状态机控制
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            spi_start <= 0;
        end else begin
            case (state)
                S_IDLE: begin
                    spi_start <= 0;
                    if (start) begin
                        // 读命令+伪数据
                        spi_data_out <= {8'h44, 24'h0}; // 8bit命令+24bit占位
                        spi_start <= 1;
                        state <= S_SEND_CMD;
                    end
                end
                S_SEND_CMD: begin
                    spi_start <= 0;
                    if (spi_done)
                        state <= S_DONE;
                end
                S_DONE: begin
                    state <= S_IDLE;
                end
            endcase
        end
    end

    // 提取24位ADC数据
    assign data_out = spi_data_in[23:0];
    assign data_valid = (state == S_DONE);

    // 实例化SPI主控
    spi_master #(
        .DATA_WIDTH(TOTAL_WIDTH),
        .CLK_DIV(25) // 按需调整
    ) u_spi_master (
        .clk(clk),
        .rst_n(rst_n),
        .start(spi_start),
        .mosi_data(spi_data_out),
        .miso_data(spi_data_in),
        .done(spi_done),
        .sclk(spi_sclk),
        .cs(spi_cs),
        .mosi(spi_mosi),
        .miso(spi_miso)
    );

endmodule