// This is a systemverilog module that performs the third step of
// ARC4 decryption (running the pseudo-random generation algorithm)

`timescale 1ps / 1ps

module prga(
    input  logic        clk,
    input  logic        rst_n,
    input  logic        en,
    output logic        rdy,
    input  logic [23:0] key,

    output logic [7:0] s_addr,
    input  logic [7:0] s_rddata,
    output logic [7:0] s_wrdata,
    output logic       s_wren,

    output logic [7:0] ct_addr,
    input  logic [7:0] ct_rddata,

    output logic [7:0] pt_addr,
    input  logic [7:0] pt_rddata,
    output logic [7:0] pt_wrdata,
    output logic       pt_wren
    );

    // state declaration
    typedef enum logic [3:0] {
        READY,
        SIGNAL_LENGTH,
        READ_LENGTH,
        SIGNAL_I,
        READ_I,
        CALCULATE_J,
        SIGNAL_J,
        READ_J,
        WRITE_I,
        WRITE_J,
        SIGNAL_I_PLUS_J_AND_CT_K,
        WRITE_K,
        WRITE_LENGTH,
        RESET
    } state_t;

    state_t curr_state, next_state;

    // counters to keep track of i, j, and k
    logic [7:0] i, j, k;

    // registers for storing length, s[i], s[j]
    logic [7:0] length, s_i, s_j;

    // next state transition
    always_ff @(posedge clk) begin
        if (!rst_n) begin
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

            // wait for en input in READY state
            READY: begin
                if (en) next_state = SIGNAL_LENGTH;
                else next_state = READY;
            end

            // send signal to read message length, move to READ_LENGTH
            SIGNAL_LENGTH: begin
                next_state = READ_LENGTH;
            end

            // read ct[0], move to SIGNAL_I
            READ_LENGTH: begin
                next_state = SIGNAL_I;
            end

            // send signal to read s[i], move to READ_I
            SIGNAL_I: begin
                next_state = READ_I;
            end

            // read s[i], move to CALCULATE_J
            READ_I: begin
                next_state = CALCULATE_J;
            end

            // calculate j, move to SIGNAL_J
            CALCULATE_J: begin
                next_state = SIGNAL_J;
            end

            // send signal to read s[j], move to READ_J
            SIGNAL_J: begin
                next_state = READ_J;
            end

            // read s[j], move to WRITE_I
            READ_J: begin
                next_state = WRITE_I;
            end

            // send signal to write s[i], move to WRITE_J
            WRITE_I: begin
                next_state = WRITE_J;
            end

            // send signal to write s[j], move to SIGNAL_I_PLUS_J_AND_CT_K
            WRITE_J: begin
                next_state = SIGNAL_I_PLUS_J_AND_CT_K;
            end

            // send signal to read s[s[i] + s[j]], and ct[k], move to WRITE_K
            SIGNAL_I_PLUS_J_AND_CT_K: begin
                next_state = WRITE_K;
            end

            // calculate pt[k] and send signal to write pt[k]
            // check if k is length of message, if not, repeat cycle from SIGNAL_I
            WRITE_K: begin
                if (k == length) next_state = WRITE_LENGTH;
                else next_state = SIGNAL_I;
            end

            // send signal to write message_length to pt[0], move to READY
            WRITE_LENGTH: begin
                next_state = READY;
            end

            // stop any running process and get ready
            RESET: begin
                next_state = READY;
            end

            default: ;
        endcase
    end

    // counter logic
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            // reset all counters and registers
            i <= 8'd1;
            j <= 8'd0;
            k <= 8'd1;
            length <= 8'd0;
            s_i <= 8'd0;
            s_j <= 8'd0;
        end else begin
            case (curr_state)

                // reset all counters
                READY: begin
                    i <= 8'd1;
                    j <= 8'd0;
                    k <= 8'd1;
                end

                // send signal to read length
                SIGNAL_LENGTH: ;

                // ct_rddata now contains length, read into length
                READ_LENGTH: begin
                    length <= ct_rddata;
                end

                // send signal to read s[i]
                SIGNAL_I: ;

                // s_rddata now contains s[i], read into s_i
                READ_I: begin
                    s_i <= s_rddata;
                end

                // calculate j
                CALCULATE_J: begin
                    j <= (j + s_i) & 8'hff;
                end

                // send signal to read s[j]
                SIGNAL_J: ;

                // s_rddata now contains s[j], read into data_j
                READ_J: begin
                    s_j <= s_rddata;
                end

                // send signal to write to s[i]
                WRITE_I: ;

                // send signal to write to s[j]
                WRITE_J: ;

                // send signal to read s[s[i] + s[j]] and ct[k]
                SIGNAL_I_PLUS_J_AND_CT_K: ;

                // s_rddata now contains s[s[i] + s[j]] and ct_rddata now contains ct[k]
                // calculate pt[k] combinationally and write to pt[k]
                // increment i and k
                WRITE_K: begin
                    k <= k + 8'd1;
                    i <= (i + 8'd1) & 8'hff;
                end

                // send signal to write length to pt[0]
                WRITE_LENGTH: ;

                default: ;
            endcase
        end
    end

    // output logic
    always_comb begin
        // default
        rdy       = 1'b0;
        s_addr    = 8'b0; // value does not matter
        s_wrdata  = 8'b0; // value does not matter
        s_wren    = 1'b0;
        ct_addr   = 8'b0; // value does not matter
        pt_addr   = 8'b0; // value does not matter
        pt_wrdata = 8'b0; // value does not matter
        pt_wren   = 1'b0;

        case (curr_state)

            // assert rdy
            READY: begin
                rdy = 1'b1;
            end

            // send signal to read ct[0]
            SIGNAL_LENGTH: begin
                ct_addr = 8'b0;
            end

            // ct_rddata now contains length, read into length
            READ_LENGTH: ;

            // send signal to read s[i]
            SIGNAL_I: begin
                s_addr = i;
            end

            // s_rddata now contains s[i], read into s_i
            READ_I: ;

            // calculate j
            CALCULATE_J: ;

            // send signal to read s[j]
            SIGNAL_J: begin
                s_addr = j;
            end

            // s_rddata now caitains s[j], read into s_j
            READ_J: ;

            // send signal to write s[i] with s_j
            WRITE_I: begin
                s_addr = i;
                s_wrdata = s_j;
                s_wren = 1'b1;
            end

            // send signal to write s[j] with s_i
            WRITE_J: begin
                s_addr = j;
                s_wrdata = s_i;
                s_wren = 1'b1;
            end

            // send signal to read s[(s[i] + s[j]) mod 256] and to read ct[k]
            SIGNAL_I_PLUS_J_AND_CT_K: begin
                s_addr = (s_i + s_j) & 8'hff;
                ct_addr = k;
            end

            // send signal to write pt[k] with calculated pt
            WRITE_K: begin
                pt_addr = k;
                pt_wrdata = s_rddata ^ ct_rddata;
                pt_wren = 1'b1;
            end

            // send signal to write pt[0] with the length
            WRITE_LENGTH: begin
                pt_addr = 8'b0;
                pt_wrdata = length;
                pt_wren = 1'b1;
            end

            default: ;
        endcase
    end



endmodule: prga
