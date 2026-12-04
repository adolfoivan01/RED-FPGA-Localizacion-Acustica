module audio_lut_5nodes (
    input  wire       clk,
    input  wire [7:0] addr,
    output wire [7:0] audio_n0,
    output wire [7:0] audio_n1,
    output wire [7:0] audio_n2,
    output wire [7:0] audio_n3,
    output wire [7:0] audio_n4
);

    audio_rom_node #(
        .NODE_ID(0), .PEAK_AMP(98),  .IMPULSE_START(38), .DECAY_SHIFT(4)
    ) rom0 (
        .clk(clk), .addr(addr), .data_out(audio_n0)
    );

    audio_rom_node #(
        .NODE_ID(1), .PEAK_AMP(12),  .IMPULSE_START(26), .DECAY_SHIFT(4)
    ) rom1 (
        .clk(clk), .addr(addr), .data_out(audio_n1)
    );

    audio_rom_node #(
        .NODE_ID(2), .PEAK_AMP(120),  .IMPULSE_START(68), .DECAY_SHIFT(4)
    ) rom2 (
        .clk(clk), .addr(addr), .data_out(audio_n2)
    );

    audio_rom_node #(
        .NODE_ID(3), .PEAK_AMP(34), .IMPULSE_START(30), .DECAY_SHIFT(4)
    ) rom3 (
        .clk(clk), .addr(addr), .data_out(audio_n3)
    );

    audio_rom_node #(
        .NODE_ID(4), .PEAK_AMP(22),  .IMPULSE_START(13), .DECAY_SHIFT(4)
    ) rom4 (
        .clk(clk), .addr(addr), .data_out(audio_n4)
    );

endmodule
