`timescale 1ns/1ps
`default_nettype none

module spi_master #(
    parameter DATA_WIDTH = 8,
    parameter CPOL = 0,
    parameter CPHA = 0
)(
    input  wire                  clk,
    input  wire                  reset,
    input  wire                  start,
    input  wire [DATA_WIDTH-1:0] tx_data,
    output reg  [DATA_WIDTH-1:0] rx_data,
    output reg                   busy,
    output reg                   done,

    // SPI signals
    output reg  sclk,
    output reg  mosi,
    input  wire miso,
    output reg  cs_n
);

    reg [DATA_WIDTH-1:0] tx_shift;
    reg [DATA_WIDTH-1:0] rx_shift;
    reg [$clog2(DATA_WIDTH):0] bit_cnt;
    reg sclk_en;
    reg [1:0] clk_div;
    reg [1:0] state;

    localparam IDLE   = 2'b00;
    localparam SETUP  = 2'b01;
    localparam SHIFT  = 2'b10;
    localparam FINISH = 2'b11;

    // Clock divider / SCLK generation
    always @(posedge clk or posedge reset) begin
        if (reset) clk_div <= 0;
        else if (sclk_en) clk_div <= clk_div + 1'b1;
        else clk_div <= 0;
    end

    always @(posedge clk or posedge reset) begin
        if (reset) sclk <= CPOL;
        else if (!sclk_en) sclk <= CPOL;
        else if (clk_div == 2'b01 || clk_div == 2'b11) sclk <= ~sclk;
    end

    reg sclk_d;
    always @(posedge clk or posedge reset) begin
        if (reset) sclk_d <= CPOL;
        else sclk_d <= sclk;
    end

    wire sclk_rise = sclk & ~sclk_d;
    wire sclk_fall = ~sclk & sclk_d;
    wire sample_edge = (CPHA==0)? sclk_rise : sclk_fall;
    wire shift_edge  = (CPHA==0)? sclk_fall : sclk_rise;

    // FSM
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state    <= IDLE;
            cs_n     <= 1'b1;
            sclk_en  <= 1'b0;
            busy     <= 1'b0;
            done     <= 1'b0;
            mosi     <= 1'b0;
            rx_data  <= 0;
            tx_shift <= 0;
            rx_shift <= 0;
            bit_cnt  <= 0;
        end else begin
            done <= 0;
            case(state)
                IDLE: begin
                    cs_n    <= 1;
                    sclk_en <= 0;
                    busy    <= 0;
                    mosi    <= 0;
                    if (start) begin
                        tx_shift <= tx_data;
                        rx_shift <= 0;
                        bit_cnt  <= DATA_WIDTH;
                        busy     <= 1;
                        state    <= SETUP;
                    end
                end
                SETUP: begin
                    cs_n    <= 0;
                    sclk_en <= 1;
                    mosi    <= tx_shift[DATA_WIDTH-1];
                    state   <= SHIFT;
                end
                SHIFT: begin
                    if (sample_edge) begin
                        rx_shift <= {rx_shift[DATA_WIDTH-2:0], miso};
                    end
                    if (shift_edge) begin
                        if (bit_cnt > 0) begin
                            bit_cnt  <= bit_cnt - 1;
                            tx_shift <= {tx_shift[DATA_WIDTH-2:0],1'b0};
                            mosi     <= tx_shift[DATA_WIDTH-2];
                        end
                        if (bit_cnt == 1) state <= FINISH;
                    end
                end
                FINISH: begin
                    cs_n    <= 1;
                    sclk_en <= 0;
                    rx_data <= rx_shift;
                    busy    <= 0;
                    done    <= 1;
                    state   <= IDLE;
                end
            endcase
        end
    end
endmodule
