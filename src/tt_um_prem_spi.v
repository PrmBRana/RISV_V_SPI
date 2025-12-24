`default_nettype none
`timescale 1ns/1ps

module tt_um_prem_spi (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

    wire reset = ~rst_n;

    assign uo_out = 8'b0;

    // Drive SCLK, MOSI, CS even when idle
    wire [7:0] spi_uio_out;
    assign uio_out[2:0] = spi_uio_out[2:0];
    assign uio_out[7:3] = 5'b0; // rest 0

    assign uio_oe = 8'b00000111; // SCLK,MOSI,CS outputs, rest input

    // Example TX data
    wire start_pulse = ena;
    wire [7:0] tx_reg = 8'hDE;
    wire [7:0] rx_data_spi;
    wire spi_busy;
    wire spi_done;

    // Tie MISO
    wire miso = uio_in[1];

    spi_master #(
        .DATA_WIDTH(8),
        .CPOL(0),
        .CPHA(0)
    ) spi_inst (
        .clk(clk),
        .reset(reset),
        .start(start_pulse),
        .tx_data(tx_reg),
        .rx_data(rx_data_spi),
        .busy(spi_busy),
        .done(spi_done),
        .sclk(spi_uio_out[0]),
        .mosi(spi_uio_out[1]),
        .miso(miso),
        .cs_n(spi_uio_out[2])
    );

endmodule
