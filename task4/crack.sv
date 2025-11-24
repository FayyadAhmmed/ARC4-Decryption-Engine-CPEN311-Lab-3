`timescale 1ps / 1ps
`include "../task3/arc4.sv"

module crack(
    input logic clk,
    input logic rst_n,
    input logic en,
    output logic rdy,
    output logic [23:0] key,
    output logic key_valid,
    output logic [7:0] ct_addr,
    input logic [7:0] ct_rddata
    );

    // internal signal definitions
    logic [7:0] pt_addr, a4_pt_addr, a4_ct_addr;
    logic [7:0] pt_wrdata;
    logic pt_wren;
    logic [7:0] pt_rddata;
    logic arc4_en;
    logic arc4_rdy;
    logic ascii_valid;

    // counters and registers
    logic [7:0] i, length;

    // state declaration
    typedef enum logic [3:0] {
        RESET,
        READY,
        READ_LENGTH,
        ARC4_ENABLE,
        ARC4_RUNNING,
        ARC4_DONE,
        CHECK_TEXT,
        CHECK_LAST_BYTE,
        UPDATE_KEY,
        NOT_FOUND,
        FOUND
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
        case (currState)
            // move to READY when ready
            RESET: begin
                if (arc4_rdy) nextState = READY;
                else nextState = RESET;
            end

            // wait for en input in READY state
            READY: begin
                if (en) nextState = READ_LENGTH;
                else nextState = READY;
            end

            // read the length of the ciphertext, move to ARC4_ENABLE
            READ_LENGTH: begin
                nextState = ARC4_ENABLE;
            end

            // assert arc4_en for one cycle
            ARC4_ENABLE: begin
                nextState = ARC4_RUNNING;
            end

            // wait for arc4 to finish (wait until arc4_rdy)
            ARC4_RUNNING: begin
                if (arc4_rdy) nextState = ARC4_DONE;
                else nextState = ARC4_RUNNING;
            end

            // move to CHECK_TEXT
            ARC4_DONE: begin
                nextState = CHECK_TEXT;
            end

            // wait for text check to complete, if valid or keys exhausted move to done, else move back to ARC4_ENABLE
            CHECK_TEXT: begin
                if (!ascii_valid) begin
                    if (key == 24'hffffff) nextState = NOT_FOUND;
                    else nextState = UPDATE_KEY;
                end else begin
                    if (i == length) nextState = CHECK_LAST_BYTE;
                    else nextState = CHECK_TEXT;
                end
            end

            // check last byte
            CHECK_LAST_BYTE: begin
                if (!ascii_valid) begin
                    if (key == 24'hffffff) nextState = NOT_FOUND;
                    else nextState = UPDATE_KEY;
                end else begin
                    nextState = FOUND;
                end
            end

            // update key
            UPDATE_KEY: begin
                nextState = ARC4_ENABLE;
            end

            // key not found
            NOT_FOUND: begin
                nextState = READY;
            end

            // key found
            FOUND: begin
                nextState = READY;
            end

            default: nextState = READY;
        endcase
    end

    // rdy-en logic
    always_comb begin
        // default
        rdy     = 1'b0;
        arc4_en = 1'b0;

        case(currState)

            READY: begin
                rdy = 1'b1;
            end

            ARC4_ENABLE: arc4_en = 1'b1;

            default: begin
                rdy     = 1'b0;
                arc4_en = 1'b0;
            end
        endcase
    end

    // ct_mem driver logic
    always_comb begin
        ct_addr = 8'd0; pt_addr = i; // default
        case (currState)
            READ_LENGTH:  ct_addr = 8'd0;
            ARC4_RUNNING: begin ct_addr = a4_ct_addr; pt_addr = a4_pt_addr; end
            ARC4_DONE: begin
                ct_addr = 8'd1;
                pt_addr = 8'd1;
            end
            CHECK_TEXT: pt_addr = i;
            default:      begin ct_addr = 8'd0; pt_addr = 8'd0; end
        endcase
    end

    // ascii_valid logic
    always_comb begin
        ascii_valid = 1'b1;
        if (currState == CHECK_TEXT || currState == CHECK_LAST_BYTE) begin
            if (!(pt_rddata >= 8'h20 && pt_rddata <= 8'h7e)) ascii_valid = 1'b0;
        end
    end

    // counter and key_valid logic
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            key <= 24'h0;
            length <= 8'd0;
            i <= 8'd0;
            key_valid <= 1'b0;
        end else begin
            case (currState)

                // send signal to read length, reset key
                READ_LENGTH: begin
                    key <= 24'h0;
                    key_valid <= 1'b0; // new cycle, key invalidated
                end

                // ct_rddata now contains length, read into length
                ARC4_ENABLE: length <= ct_rddata;

                // reset i to 2; this state combinationally sets ct_addr to 1, next i has to be 2
                ARC4_DONE: i <= 8'd1;

                // increment i
                CHECK_TEXT: i <= i + 8'd1;

                // update key (increment)
                UPDATE_KEY: key <= key + 24'h1;

                FOUND: key_valid <= 1'b1;

                default: ;
            endcase
        end
    end

    // this memory must have the length-prefixed plaintext if key_valid
    pt_mem pt(
        .address(pt_addr),
        .clock  (clk),
        .data   (pt_wrdata),
        .wren   (pt_wren),
        .q      (pt_rddata)
        );

    arc4 a4(
        .clk       (clk),
        .rst_n     (rst_n),
        .en        (arc4_en),
        .rdy       (arc4_rdy),
        .key       (key),
        .ct_addr   (a4_ct_addr),
        .ct_rddata (ct_rddata),
        .pt_addr   (a4_pt_addr),
        .pt_rddata (pt_rddata),
        .pt_wrdata (pt_wrdata),
        .pt_wren   (pt_wren)
        );

endmodule: crack
