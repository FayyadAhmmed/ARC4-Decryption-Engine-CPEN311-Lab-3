module prga(
    input logic clk,
    input logic rst_n,
    input logic en,
    output logic rdy,
    input logic [23:0] key,

    output logic [7:0] s_addr,
    input logic [7:0] s_rddata,
    output logic [7:0] s_wrdata,
    output logic s_wren,

    output logic [7:0] ct_addr,
    input logic [7:0] ct_rddata,

    output logic [7:0] pt_addr,
    input logic [7:0] pt_rddata,
    output logic [7:0] pt_wrdata,
    output logic pt_wren
    );

    // state declaration
    typedef enum logic [3:0] {
        READY,
        READ_LENGTH,
        READ_I,
        READ_J,
        WRITE_I,
        WRITE_J,
        READ_IJ_K,
        WRITE_K,
        WRITE_LENGTH,
        RESET
    } state_t;

    state_t currState, nextState;

    // counters and registers
    logic [7:0] i, j, k, length, new_j, temp_i, temp_j;

    // next state transition
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            currState <= RESET;
        end else begin
            currState <= nextState;
        end
    end

    // state transition logic
    always_comb begin
        case (currState)

            // wait for en input in READY state
            READY: begin
                if (en) nextState = READ_LENGTH;
                else nextState = READY;
            end

            // send signal to read the message length, move to READ_I
            READ_LENGTH: begin
                nextState = READ_I;
            end

            // send signal to read s[i], move to READ_J
            READ_I: begin
                nextState = READ_J;
            end

            // read s[i], send signal to read s[j], move to WRITE_I
            READ_J: begin
                nextState = WRITE_I;
            end

            // read s[i], calculate j, send signal to write s[i], move to WRITE_J
            WRITE_I: begin
                nextState = WRITE_J;
            end

            // send signal to write s[j], move to READ_IJ
            WRITE_J: begin
                nextState = READ_IJ_K;
            end

            // send signal to read s[s[i] + s[j]], and ct[k], move to WRITE_K
            READ_IJ_K: begin
                nextState = WRITE_K;
            end

            // read s[s[i] + s[j]] and ct[k], calculate pt and send signal to write pt[k], check if k is length of message, if not, repeat cycle from READ_I
            WRITE_K: begin
                if (k == length) nextState = WRITE_LENGTH;
                else nextState = READ_I;
            end

            // send signal to write message_length to pt[0], move to READY
            WRITE_LENGTH: begin
                nextState = READY;
            end

            // stop any running process and get ready
            RESET: begin
                nextState = READY;
            end

            default: nextState = READY;
        endcase
    end

    // counter logic
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            i <= 8'd0;
            j <= 8'd0;
            k <= 8'd1;
            length <= 8'd0;
            temp_i <= 8'd0;
            temp_j <= 8'd0;
        end else begin
            case (currState)

                // increment i, send signal to read length
                READ_LENGTH: begin
                    i <= (i + 8'd1) & 8'hff;
                end

                // ct_rddata now contains length, read into length, send signal to read s[i]
                READ_I: begin
                    length <= ct_rddata;
                end

                // s_rddata now contains s[i], read into temp_i, update j to new_j, send signal to read s[j]
                READ_J: begin
                    temp_i <= s_rddata;
                    j <= new_j;
                end

                // s_rddata now contains s[j], read into temp_j
                WRITE_I: begin
                    temp_j <= s_rddata;
                end

                // update i
                WRITE_J: begin
                    i <= (i + 8'd1) & 8'hff;
                end

                // send signal to read s[s[i] + s[j]] and pt[k]
                READ_IJ_K: ;

                // s_rddata now contains s[s[i] + s[j]] and ct_rddata now contains ct[k], calculate pt[k] combinationally, update k
                WRITE_K: begin
                    k <= k + 8'd1;
                end

                // send signal to write length to pt[0]
                WRITE_LENGTH: ;

                default: begin
                    i <= 8'd0;
                    j <= 8'd0;
                    k <= 8'd1;
                    length <= 8'd0;
                    temp_i <= 8'd0;
                    temp_j <= 8'd0;
                end
            endcase
        end
    end

    // new_j logic (only valid in READ_J state)
    always_comb begin
        if (currState == READ_J) new_j = (j + s_rddata) & 8'hff;
        else new_j = 8'd0;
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

        case (currState)

            // assert rdy
            READY: begin
                rdy = 1'b1;
            end

            // send signal to read ct[0]
            READ_LENGTH: begin
                ct_addr = 8'b0;
            end

            // send signal to read s[i]
            READ_I: begin
                s_addr = i;
            end

            // send signal to read s[new_j]
            READ_J: begin
                s_addr = new_j;
            end

            // send signal to write s[i] with s[new_j]
            WRITE_I: begin
                s_addr = i;
                // s_wrdata = temp_j; // temp_j is not initialised yet (will be next cycle)
                s_wrdata = s_rddata; // this is s[j]
                s_wren = 1'b1;
            end

            // send signal to write s[j] with s[i] (by this time, j = new_j, and temp_i = s[i])
            WRITE_J: begin
                s_addr = j;
                s_wrdata = temp_i;
                s_wren = 1'b1;
            end

            // send signal to read s[(s[i] + s[j]) mod 256] and to read ct[k]
            READ_IJ_K: begin
                s_addr = (temp_i + temp_j) & 8'hff;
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

            default: begin
                rdy       = 1'b0;
                s_addr    = 8'b0; // value does not matter
                s_wrdata  = 8'b0; // value does not matter
                s_wren    = 1'b0;
                ct_addr   = 8'b0; // value does not matter
                pt_addr   = 8'b0; // value does not matter
                pt_wrdata = 8'b0; // value does not matter
                pt_wren   = 1'b0;
            end
        endcase
    end



endmodule: prga
