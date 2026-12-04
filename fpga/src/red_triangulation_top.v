`timescale 1ns/1ps

module red_triangulation_top #(
    parameter CLK_FREQ  = 50000000,
    parameter FS        = 48000,
    parameter BAUD_RATE = 115200
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       start_trig,
    output wire       uart_tx,
    output reg  [2:0] top1_id,
    output reg  [2:0] top2_id,
    output reg  [2:0] top3_id,
    output reg        frame_ready
);

    // 1. Generador de tick a 48 kHz
    localparam SAMPLE_DIV = CLK_FREQ / FS;
    reg [31:0] sample_cnt;
    reg        sample_tick;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sample_cnt  <= 32'd0;
            sample_tick <= 1'b0;
        end else if (sample_cnt >= (SAMPLE_DIV - 1)) begin
            sample_cnt  <= 32'd0;
            sample_tick <= 1'b1;
        end else begin
            sample_cnt  <= sample_cnt + 32'd1;
            sample_tick <= 1'b0;
        end
    end

    // 2. Instancia de las 5 ROMs de audio (256 muestras c/u)
    reg  [7:0] sample_addr;
    wire [7:0] audio_n0;
    wire [7:0] audio_n1;
    wire [7:0] audio_n2;
    wire [7:0] audio_n3;
    wire [7:0] audio_n4;

    audio_lut_5nodes u_roms (
        .clk(clk),
        .addr(sample_addr),
        .audio_n0(audio_n0),
        .audio_n1(audio_n1),
        .audio_n2(audio_n2),
        .audio_n3(audio_n3),
        .audio_n4(audio_n4)
    );

    // 3. Acumuladores de intensidad (suma de muestra - 128 en 256 muestras)
    reg [19:0] acc0, acc1, acc2, acc3, acc4;
    reg [15:0] int0, int1, int2, int3, int4;
    reg [7:0]  rad0, rad1, rad2;

    localparam [2:0]
        S_IDLE      = 3'd0,
        S_CAPTURE   = 3'd1,
        S_CALC_INT  = 3'd2,
        S_RANK_TOP3 = 3'd3,
        S_SEND_UART = 3'd4;

    reg [2:0] state;
    reg [8:0] sample_idx;

    function [7:0] abs_dev128;
        input [7:0] val;
        begin
            if (val >= 8'd128)
                abs_dev128 = val - 8'd128;
            else
                abs_dev128 = 8'd128 - val;
        end
    endfunction

    function [7:0] int_to_radius;
        input [15:0] inten;
        reg [15:0] inv_val;
        begin
            if (inten >= 16'd6000)
                int_to_radius = 8'd15;
            else if (inten >= 16'd4000)
                int_to_radius = 8'd25;
            else if (inten >= 16'd2500)
                int_to_radius = 8'd40;
            else if (inten >= 16'd1200)
                int_to_radius = 8'd60;
            else begin
                inv_val = 16'd120 - (inten >> 5);
                if (inv_val < 16'd20)
                    int_to_radius = 8'd20;
                else
                    int_to_radius = inv_val[7:0];
            end
        end
    endfunction

    reg [2:0]  t1_id_r, t2_id_r, t3_id_r;
    reg [15:0] t1_val_r, t2_val_r, t3_val_r;
    reg [2:0]  rank_step;

    // 4. Transmisor UART (8N1) - señales declaradas una sola vez
    localparam BIT_DIV = CLK_FREQ / BAUD_RATE;
    reg [31:0] baud_cnt;
    reg [3:0]  bit_idx;
    reg [9:0]  tx_shift;
    reg        tx_busy;
    reg [7:0]  tx_byte;
    reg        tx_load;
    reg [3:0]  pkt_idx;

    assign uart_tx = tx_busy ? tx_shift[0] : 1'b1;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            baud_cnt <= 32'd0;
            bit_idx  <= 4'd0;
            tx_shift <= 10'h3FF;
            tx_busy  <= 1'b0;
        end else if (tx_load && !tx_busy) begin
            tx_shift <= {1'b1, tx_byte, 1'b0};
            bit_idx  <= 4'd10;
            baud_cnt <= 32'd0;
            tx_busy  <= 1'b1;
        end else if (tx_busy) begin
            if (baud_cnt >= (BIT_DIV - 1)) begin
                baud_cnt <= 32'd0;
                tx_shift <= {1'b1, tx_shift[9:1]};
                if (bit_idx == 4'd1)
                    tx_busy <= 1'b0;
                else
                    bit_idx <= bit_idx - 4'd1;
            end else begin
                baud_cnt <= baud_cnt + 32'd1;
            end
        end
    end

    // 5. Máquina de estados principal
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= S_IDLE;
            sample_addr <= 8'd0;
            sample_idx  <= 9'd0;
            frame_ready <= 1'b0;
            top1_id     <= 3'd0;
            top2_id     <= 3'd0;
            top3_id     <= 3'd0;
            acc0        <= 20'd0;
            acc1        <= 20'd0;
            acc2        <= 20'd0;
            acc3        <= 20'd0;
            acc4        <= 20'd0;
            int0        <= 16'd0;
            int1        <= 16'd0;
            int2        <= 16'd0;
            int3        <= 16'd0;
            int4        <= 16'd0;
            rad0        <= 8'd0;
            rad1        <= 8'd0;
            rad2        <= 8'd0;
            t1_id_r     <= 3'd0;
            t2_id_r     <= 3'd0;
            t3_id_r     <= 3'd0;
            t1_val_r    <= 16'd0;
            t2_val_r    <= 16'd0;
            t3_val_r    <= 16'd0;
            rank_step   <= 3'd0;
            tx_load     <= 1'b0;
            tx_byte     <= 8'd0;
            pkt_idx     <= 4'd0;
        end else begin
            tx_load <= 1'b0;

            case (state)
                S_IDLE: begin
                    frame_ready <= 1'b0;
                    if (start_trig) begin
                        sample_addr <= 8'd0;
                        sample_idx  <= 9'd0;
                        acc0        <= 20'd0;
                        acc1        <= 20'd0;
                        acc2        <= 20'd0;
                        acc3        <= 20'd0;
                        acc4        <= 20'd0;
                        state       <= S_CAPTURE;
                    end
                end

                S_CAPTURE: begin
                    if (sample_tick) begin
                        acc0 <= acc0 + abs_dev128(audio_n0);
                        acc1 <= acc1 + abs_dev128(audio_n1);
                        acc2 <= acc2 + abs_dev128(audio_n2);
                        acc3 <= acc3 + abs_dev128(audio_n3);
                        acc4 <= acc4 + abs_dev128(audio_n4);

                        if (sample_idx == 9'd255) begin
                            state <= S_CALC_INT;
                        end else begin
                            sample_idx  <= sample_idx + 9'd1;
                            sample_addr <= sample_addr + 8'd1;
                        end
                    end
                end

                S_CALC_INT: begin
                    int0      <= acc0[15:0];
                    int1      <= acc1[15:0];
                    int2      <= acc2[15:0];
                    int3      <= acc3[15:0];
                    int4      <= acc4[15:0];
                    t1_id_r   <= 3'd0; t1_val_r <= 16'd0;
                    t2_id_r   <= 3'd0; t2_val_r <= 16'd0;
                    t3_id_r   <= 3'd0; t3_val_r <= 16'd0;
                    rank_step <= 3'd0;
                    state     <= S_RANK_TOP3;
                end

                S_RANK_TOP3: begin
                    case (rank_step)
                        3'd0: begin
                            if (int0 > t1_val_r) begin
                                t3_id_r <= t2_id_r; t3_val_r <= t2_val_r;
                                t2_id_r <= t1_id_r; t2_val_r <= t1_val_r;
                                t1_id_r <= 3'd0;    t1_val_r <= int0;
                            end else if (int0 > t2_val_r) begin
                                t3_id_r <= t2_id_r; t3_val_r <= t2_val_r;
                                t2_id_r <= 3'd0;    t2_val_r <= int0;
                            end else if (int0 > t3_val_r) begin
                                t3_id_r <= 3'd0;    t3_val_r <= int0;
                            end
                            rank_step <= 3'd1;
                        end
                        3'd1: begin
                            if (int1 > t1_val_r) begin
                                t3_id_r <= t2_id_r; t3_val_r <= t2_val_r;
                                t2_id_r <= t1_id_r; t2_val_r <= t1_val_r;
                                t1_id_r <= 3'd1;    t1_val_r <= int1;
                            end else if (int1 > t2_val_r) begin
                                t3_id_r <= t2_id_r; t3_val_r <= t2_val_r;
                                t2_id_r <= 3'd1;    t2_val_r <= int1;
                            end else if (int1 > t3_val_r) begin
                                t3_id_r <= 3'd1;    t3_val_r <= int1;
                            end
                            rank_step <= 3'd2;
                        end
                        3'd2: begin
                            if (int2 > t1_val_r) begin
                                t3_id_r <= t2_id_r; t3_val_r <= t2_val_r;
                                t2_id_r <= t1_id_r; t2_val_r <= t1_val_r;
                                t1_id_r <= 3'd2;    t1_val_r <= int2;
                            end else if (int2 > t2_val_r) begin
                                t3_id_r <= t2_id_r; t3_val_r <= t2_val_r;
                                t2_id_r <= 3'd2;    t2_val_r <= int2;
                            end else if (int2 > t3_val_r) begin
                                t3_id_r <= 3'd2;    t3_val_r <= int2;
                            end
                            rank_step <= 3'd3;
                        end
                        3'd3: begin
                            if (int3 > t1_val_r) begin
                                t3_id_r <= t2_id_r; t3_val_r <= t2_val_r;
                                t2_id_r <= t1_id_r; t2_val_r <= t1_val_r;
                                t1_id_r <= 3'd3;    t1_val_r <= int3;
                            end else if (int3 > t2_val_r) begin
                                t3_id_r <= t2_id_r; t3_val_r <= t2_val_r;
                                t2_id_r <= 3'd3;    t2_val_r <= int3;
                            end else if (int3 > t3_val_r) begin
                                t3_id_r <= 3'd3;    t3_val_r <= int3;
                            end
                            rank_step <= 3'd4;
                        end
                        3'd4: begin
                            if (int4 > t1_val_r) begin
                                t3_id_r <= t2_id_r; t3_val_r <= t2_val_r;
                                t2_id_r <= t1_id_r; t2_val_r <= t1_val_r;
                                t1_id_r <= 3'd4;    t1_val_r <= int4;
                            end else if (int4 > t2_val_r) begin
                                t3_id_r <= t2_id_r; t3_val_r <= t2_val_r;
                                t2_id_r <= 3'd4;    t2_val_r <= int4;
                            end else if (int4 > t3_val_r) begin
                                t3_id_r <= 3'd4;    t3_val_r <= int4;
                            end
                            rank_step <= 3'd5;
                        end
                        default: begin
                            top1_id     <= t1_id_r;
                            top2_id     <= t2_id_r;
                            top3_id     <= t3_id_r;
                            rad0        <= int_to_radius(t1_val_r);
                            rad1        <= int_to_radius(t2_val_r);
                            rad2        <= int_to_radius(t3_val_r);
                            pkt_idx     <= 4'd0;
                            frame_ready <= 1'b1;
                            state       <= S_SEND_UART;
                        end
                    endcase
                end

                S_SEND_UART: begin
                    if (!tx_busy && !tx_load) begin
                        case (pkt_idx)
                            4'd0: tx_byte <= 8'h24; // '$'
                            4'd1: tx_byte <= 8'h54; // 'T'
                            4'd2: tx_byte <= 8'h52; // 'R'
                            4'd3: tx_byte <= 8'h49; // 'I'
                            4'd4: tx_byte <= {5'b00000, top1_id};
                            4'd5: tx_byte <= {5'b00000, top2_id};
                            4'd6: tx_byte <= {5'b00000, top3_id};
                            4'd7: tx_byte <= rad0;
                            4'd8: tx_byte <= rad1;
                            4'd9: tx_byte <= rad2;
                            default: tx_byte <= 8'h0A;
                        endcase
                        tx_load <= 1'b1;

                        if (pkt_idx == 4'd9)
                            state <= S_IDLE;
                        else
                            pkt_idx <= pkt_idx + 4'd1;
                    end
                end

                default: state <= S_IDLE;
            endcase
        end
    end

endmodule
