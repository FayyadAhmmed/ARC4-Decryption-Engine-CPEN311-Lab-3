`timescale 1ps / 1ps
`include "../task1/init.sv"
`include "../task2/ksa.sv"

module arc4(
    input logic clk,
    input logic rst_n,
    input logic en,
    output logic rdy,
    input logic [23:0] key,

    output logic [7:0] ct_addr,
    input logic [7:0] ct_rddata,

    output logic [7:0] pt_addr,
    input logic [7:0] pt_rddata,
    output logic [7:0] pt_wrdata,
    output logic pt_wren
    );

    // internal signal definitions
    logic [7:0] address, init_addr, ksa_addr, prga_s_addr;
    logic [7:0] wrdata, init_wrdata, ksa_wrdata, prga_s_wrdata;
    logic wren, init_wren, ksa_wren, prga_s_wren;
    logic [7:0] q, ksa_rddata, prga_s_rddata;
    logic init_en, ksa_en, prga_en;
    logic init_rdy, ksa_rdy, prga_rdy;

    // state declaration
    typedef enum logic [3:0] {
        RESET,
        READY,
        INIT_ENABLE,
        INIT_RUNNING,
        INIT_DONE,
        KSA_RUNNING,
        KSA_DONE,
        PRGA_RUNNING,
        PRGA_DONE
    } state_t;

    state_t currState, nextState;

    // next state transition
    always_ff @(posedge clk) begin
        if(!rst_n) begin
            currState <= RESET;
        end else begin
            currState <= nextState;
        end
    end

    // state transition logic
    always_comb begin
        unique case (currState)
            // move to READY when rdy
            RESET: begin
                if (init_rdy && ksa_rdy && prga_rdy) nextState = READY;
                else nextState = RESET;
            end

            // wait for en input in READY state
            READY: begin
                if (en) nextState = INIT_ENABLE;
                else nextState = READY;
            end

            // assert init_en for one cycle
            INIT_ENABLE: begin
                nextState = INIT_RUNNING;
            end

            // wait for init to finish (wait until init_rdy)
            INIT_RUNNING: begin
                if (init_rdy) nextState = INIT_DONE;
                else nextState = INIT_RUNNING;
            end

            // init complete, assert ksa_en for one cycle
            INIT_DONE: begin
                nextState = KSA_RUNNING;
            end

            // wait for ksa to finish (wait until ksa_rdy)
            KSA_RUNNING: begin
                if (ksa_rdy) nextState = KSA_DONE;
                else nextState = KSA_RUNNING;
            end

            // ksa complete, assert prga_en for one cycle
            KSA_DONE: begin
                nextState = PRGA_RUNNING;
            end

            // wait for prga to finish (wait until prga_rdy)
            PRGA_RUNNING: begin
                if (prga_rdy) nextState = PRGA_DONE;
                else nextState = PRGA_RUNNING;
            end

            // prga complete, wait until all modules ready before moving to ready
            PRGA_DONE: begin
                if (init_rdy && ksa_rdy && prga_rdy) nextState = READY;
                else nextState = PRGA_DONE;
            end

            default: nextState = READY;
        endcase
    end

    // output logic
    always_comb begin
        rdy     = 1'b0;
        init_en = 1'b0;
        ksa_en  = 1'b0;
        prga_en = 1'b0;
        case (currState)
            READY:       rdy     = 1'b1;
            INIT_ENABLE: init_en = 1'b1;
            INIT_DONE:   ksa_en  = 1'b1;
            KSA_DONE:    prga_en = 1'b1;

            default: begin
                rdy     = 1'b0;
                init_en = 1'b0;
                ksa_en  = 1'b0;
                prga_en = 1'b0;
            end
        endcase
    end

    // s_mem driver logic
    always_comb begin
        // default
        wren = 1'b0;
        address = 8'b0;
        wrdata = 8'd0;
        ksa_rddata = 8'b0;
        prga_s_rddata = 8'b0;

        case (currState)
            INIT_RUNNING: begin
                wren    = init_wren;
                address = init_addr;
                wrdata  = init_wrdata;
            end

            KSA_RUNNING:  begin
                wren    = ksa_wren;
                address = ksa_addr;
                wrdata  = ksa_wrdata;
                ksa_rddata = q;
            end

            PRGA_RUNNING: begin
                wren    = prga_s_wren;
                address = prga_s_addr;
                wrdata  = prga_s_wrdata;
                prga_s_rddata = q;
            end

            default: begin
                wren = 1'b0;
                address = 8'b0;
                wrdata = 8'd0;
                ksa_rddata = 8'b0;
                prga_s_rddata = 8'b0;
            end
        endcase
    end

    s_mem s(
        .address(address),
        .clock  (clk),
        .data   (wrdata),
        .wren   (wren),
        .q      (q)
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
