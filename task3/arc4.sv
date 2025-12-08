// This is a systemverilog module that combines the three steps of
// ARC4 decryption (init, ksa, prga)

`timescale 1ps / 1ps
`include "../task1/init.sv"
`include "../task2/ksa.sv"
`include "prga.sv"

module arc4(
    input  logic        clk,
    input  logic        rst_n,
    input  logic        en,
    output logic        rdy,
    input  logic [23:0] key,

    output logic [7:0]  ct_addr,
    input  logic [7:0]  ct_rddata,

    output logic [7:0]  pt_addr,
    input  logic [7:0]  pt_rddata,
    output logic [7:0]  pt_wrdata,
    output logic        pt_wren
    );

    // internal signal definitions
    logic                init_en,     ksa_en,     prga_en;       // en
    logic                init_rdy,    ksa_rdy,    prga_rdy;      // rdy
    logic [7:0] addr,    init_addr,   ksa_addr,   prga_s_addr;   // addr
    logic [7:0] wrdata,  init_wrdata, ksa_wrdata, prga_s_wrdata; // wrdata
    logic       wren,    init_wren,   ksa_wren,   prga_s_wren;   // wren
    logic [7:0] rddata,               ksa_rddata, prga_s_rddata; // rddata

    // state declaration
    typedef enum logic [3:0] {
        RESET,
        READY,
        INIT_START,
        INIT_RUNNING,
        INIT_DONE_KSA_START,
        KSA_RUNNING,
        KSA_DONE_PRGA_START,
        PRGA_RUNNING,
        PRGA_DONE
    } state_t;

    state_t curr_state, next_state;

    // next state transition
    always_ff @(posedge clk) begin
        if(!rst_n) begin
            curr_state <= RESET;
        end else begin
            curr_state <= next_state;
        end
    end

    // state transition logic
    always_comb begin
        // hold current state by default
        next_state = curr_state;

        case (curr_state)
            // move to READY when rdy
            RESET: begin
                if (init_rdy && ksa_rdy && prga_rdy) next_state = READY;
                else next_state = RESET;
            end

            // wait for en input in READY state
            READY: begin
                if (en) next_state = INIT_START;
                else next_state = READY;
            end

            // assert init_en for one cycle
            INIT_START: begin
                next_state = INIT_RUNNING;
            end

            // wait for init to finish (wait until init_rdy)
            INIT_RUNNING: begin
                if (init_rdy) next_state = INIT_DONE_KSA_START;
                else next_state = INIT_RUNNING;
            end

            // init complete, assert ksa_en for one cycle
            INIT_DONE_KSA_START: begin
                next_state = KSA_RUNNING;
            end

            // wait for ksa to finish (wait until ksa_rdy)
            KSA_RUNNING: begin
                if (ksa_rdy) next_state = KSA_DONE_PRGA_START;
                else next_state = KSA_RUNNING;
            end

            // ksa complete, assert prga_en for one cycle
            KSA_DONE_PRGA_START: begin
                next_state = PRGA_RUNNING;
            end

            // wait for prga to finish (wait until prga_rdy)
            PRGA_RUNNING: begin
                if (prga_rdy) next_state = PRGA_DONE;
                else next_state = PRGA_RUNNING;
            end

            // prga complete, wait until all modules ready before moving to ready
            PRGA_DONE: begin
                if (init_rdy && ksa_rdy && prga_rdy) next_state = READY;
                else next_state = PRGA_DONE;
            end

            default: ;
        endcase
    end

    // rdy-en logic
    always_comb begin

        // default
        rdy     = 1'b0;
        init_en = 1'b0;
        ksa_en  = 1'b0;
        prga_en = 1'b0;

        case (curr_state)
            READY:               rdy     = 1'b1;
            INIT_START:          init_en = 1'b1;
            INIT_DONE_KSA_START: ksa_en  = 1'b1;
            KSA_DONE_PRGA_START: prga_en = 1'b1;
            default: ;
        endcase
    end

    // s_mem driver logic
    always_comb begin

        // default
        wren          = 1'b0;
        addr          = 8'b0;
        wrdata        = 8'd0;
        ksa_rddata    = 8'b0;
        prga_s_rddata = 8'b0;

        case (curr_state)
            INIT_RUNNING: begin
                wren   = init_wren;
                addr   = init_addr;
                wrdata = init_wrdata;
            end

            KSA_RUNNING:  begin
                wren       = ksa_wren;
                addr       = ksa_addr;
                wrdata     = ksa_wrdata;
                ksa_rddata = rddata;
            end

            PRGA_RUNNING: begin
                wren          = prga_s_wren;
                addr          = prga_s_addr;
                wrdata        = prga_s_wrdata;
                prga_s_rddata = rddata;
            end

            default: ;
        endcase
    end

    s_mem s(
        .address(addr),
        .clock  (clk),
        .data   (wrdata),
        .wren   (wren),
        .q      (rddata)
        );

    init i(
        .clk    (clk),
        .rst_n  (rst_n),
        .en     (init_en),
        .rdy    (init_rdy),
        .addr   (init_addr),
        .wrdata (init_wrdata),
        .wren   (init_wren)
        );

    ksa k(
        .clk    (clk),
        .rst_n  (rst_n),
        .en     (ksa_en),
        .rdy    (ksa_rdy),
        .key    (key),
        .addr   (ksa_addr),
        .rddata (ksa_rddata),
        .wrdata (ksa_wrdata),
        .wren   (ksa_wren)
        );

    prga p(
        .clk    (clk),
        .rst_n  (rst_n),
        .en     (prga_en),
        .rdy    (prga_rdy),
        .key    (key),

        .s_addr    (prga_s_addr),
        .s_rddata  (prga_s_rddata),
        .s_wrdata  (prga_s_wrdata),
        .s_wren    (prga_s_wren),

        .ct_addr   (ct_addr),
        .ct_rddata (ct_rddata),

        .pt_addr   (pt_addr),
        .pt_rddata (pt_rddata),
        .pt_wrdata (pt_wrdata),
        .pt_wren   (pt_wren)
        );

endmodule: arc4
