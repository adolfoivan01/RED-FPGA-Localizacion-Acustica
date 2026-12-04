// Crea una memoria de 256 posiciones para las muestras
// de 48 kMz con 8 bits por muestra
`timescale 1ns/1ps

module audio_rom_node #(
    parameter NODE_ID       = 0,
    parameter PEAK_AMP      = 110,
    parameter IMPULSE_START = 40,
    parameter DECAY_SHIFT   = 4
)(
    input  wire       clk,
    input  wire [7:0] addr,
    output reg  [7:0] data_out
);

    reg [7:0] mem [0:255]; // Tamaño memoria
    integer i;
    integer env;
    integer osc;
    integer sample_val;
	
    initial begin
        for (i = 0; i < 256; i = i + 1) begin
            if (((i * 3) % 16) < 8)
                osc = 1;
            else
                osc = -1;

            if (i < IMPULSE_START) begin
                env = 2 + ((i + NODE_ID * 3) % 3);
                if ((i % 2) == 0)
                    sample_val = 128 + env;
                else
                    sample_val = 128 - env;
            end else begin
                env = PEAK_AMP >> ((i - IMPULSE_START) >> DECAY_SHIFT);
                sample_val = 128 + (osc * env) + (((i * (NODE_ID + 1)) % 5) - 2);
            end

            if (sample_val > 255) sample_val = 255;
            if (sample_val < 0)   sample_val = 0;

            mem[i] = sample_val[7:0];
        end
    end

    always @(posedge clk) begin
        data_out <= mem[addr];
    end

endmodule
