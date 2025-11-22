`timescale 1ps / 1ps

module task1(
    input logic CLOCK_50,
    input logic [3:0] KEY,
    input logic [9:0] SW,
    output logic [6:0] HEX0,
    output logic [6:0] HEX1,
    output logic [6:0] HEX2,
    output logic [6:0] HEX3,
    output logic [6:0] HEX4,
    output logic [6:0] HEX5,
    output logic [9:0] LEDR
    );

    // internal signal definitions
    logic rst_n;
    logic [7:0] address;
    logic [7:0] wrdata;
    logic wren;
    logic [7:0] q;
    logic en;
    logic rdy;

    assign rst_n = KEY[3];


    s_mem s(
        .address(address),
        .clock  (CLOCK_50),
        .data   (wrdata),
        .wren   (wren),
        .q      (q)
        );

    init init(
        .clk    (CLOCK_50),
        .rst_n  (rst_n),
        .en     (en),
        .rdy    (rdy),
        .addr   (address),
        .wrdata (wrdata),
        .wren   (wren)
        );

endmodule: task1
