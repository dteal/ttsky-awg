/*
 * Copyright (c) 2024 Daniel Teal
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_dteal_awg (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

// Pinout:
// ui_in[0] = sclk
// ui_in[1] = mosi
// ui_in[2] = load
// ui_in[3] = enable
// ui_in[4] = div_2
// ui_in[5] = div_4
// ui_in[6] = div_16
// ui_in[7] = div_256

// don't use bidirectional pins
assign uio_out = 0;
assign uio_oe  = 0;
// don't use these pins, but keep a wire here to prevent warnings
wire _unused = &{ena, uio_in};

// ===== SPI =====

// Shift waveform data in. MOSI only, no MISO or CS (so is it really SPI? IDK)
// Keep it simple: SPI for wave data only, other pins for other things
// For each of 8 time points, each output is on or off.
// cs is used to (theoretically) run many AWGs in parallel.

wire sclk;
wire mosi;
assign sclk = ui_in[0];
assign mosi = ui_in[1];
// manually find sclk edge
reg sclk_prev;
wire sclk_rising;
assign sclk_rising = sclk & !sclk_prev;
// stored data
localparam OUT_PINS = 8;
reg [OUT_PINS*8-1:0] wave_data_input;
always @(posedge clk) begin // SPI clock subordinate to system clock
    if (!rst_n) begin
        sclk_prev <= 1; // don't trigger when sclk held high through reset
        wave_data_input <= 0;
    end else begin
        sclk_prev <= sclk;
        if (sclk_rising) begin
            wave_data_input <= {wave_data_input << 1, mosi};
        end
    end
end

wire load;
assign load = ui_in[2];
wire div_2;
wire div_4;
wire div_16;
wire div_256;
assign div_2 = ui_in[4];
assign div_4 = ui_in[5];
assign div_16 = ui_in[6];
assign div_256 = ui_in[7];
wire enable;
assign enable = ui_in[3];
assign uo_out[0] = enable;
assign uo_out[1] = enable;
assign uo_out[2] = enable;
assign uo_out[3] = enable;
assign uo_out[4] = enable;
assign uo_out[5] = enable;
assign uo_out[6] = enable;
assign uo_out[7] = enable;

/*

// ===== Load data =====

// We want the waveform generator to run continuously even when new data
// is loaded in, so keep a secondary copy of waveform data and switch
// loaded data into it in one go.

wire load;
assign load = ui_in[2];
// manually find load edge
reg load_prev;
wire load_rising;
assign load_rising = load & !load_prev;
reg [OUT_PINS*8-1:0] wave_data_active;
always @(posedge clk) begin
    if (!rst_n) begin
        load_prev <= 1; // don't trigger when load held high through reset
        wave_data_active <= 0;
    end else begin
        load_prev <= load;
        if (load_rising) begin
            wave_data_active <= wave_data_input;
        end
    end
end

// ===== Waveform clock =====

reg [7:0] wave_time; // unary counter to make output logic simple

wire       div_2;
reg        div_2_counter;
reg        div_2_result;
wire       div_4;
reg  [1:0] div_4_counter;
reg        div_4_result;
wire       div_16;
reg  [3:0] div_16_counter;
reg        div_16_result;
wire       div_256;
reg  [7:0] div_256_counter;
reg        div_256_result;

assign div_2 = ui_in[4];
assign div_4 = ui_in[5];
assign div_16 = ui_in[6];
assign div_256 = ui_in[7];

always @(posedge clk) begin
    if (!rst_n) begin
        wave_time <= 0;
        div_2_counter <= 0;
        div_2_result <= 0;
        div_4_counter <= 0;
        div_4_result <= 0;
        div_16_counter <= 0;
        div_16_result <= 0;
        div_256_counter <= 0;
        div_256_result <= 0;
    end else begin
        div_2_counter <= div_2_counter + 1;
        div_2_result <= div_2 ? (div_2_counter==0) : clk;
        div_4_counter <= div_4_counter + div_2_result;
        div_4_result <= div_4 ? (div_4_counter==0) : div_2_result;
        div_16_counter <= div_16_counter + div_4_result;
        div_16_result <= div_16 ? (div_16_counter==0) : div_4_result;
        div_256_counter <= div_256_counter + div_16_result;
        div_256_result <= div_256 ? (div_256_counter==0) : div_16_result;

        // increment output time
        if (div_256_result == 1) begin
            if (wave_time == 8'b10000000) begin
                wave_time <= 8'b1;
            end else begin
                wave_time <= wave_time << div_256_result;
            end
        end
    end
end

// ===== Output data =====

wire enable;
assign enable = ui_in[3];
wire [7:0] pin0_vals;
wire [7:0] pin1_vals;
wire [7:0] pin2_vals;
wire [7:0] pin3_vals;
wire [7:0] pin4_vals;
wire [7:0] pin5_vals;
wire [7:0] pin6_vals;
wire [7:0] pin7_vals;
assign {pin0_vals, pin1_vals, pin2_vals, pin3_vals,
        pin4_vals, pin5_vals, pin6_vals, pin7_vals} = wave_data_active;
assign uo_out[0] = enable & |(pin0_vals & wave_time);
assign uo_out[1] = enable & |(pin1_vals & wave_time);
assign uo_out[2] = enable & |(pin2_vals & wave_time);
assign uo_out[3] = enable & |(pin3_vals & wave_time);
assign uo_out[4] = enable & |(pin4_vals & wave_time);
assign uo_out[5] = enable & |(pin5_vals & wave_time);
assign uo_out[6] = enable & |(pin6_vals & wave_time);
assign uo_out[7] = enable & |(pin7_vals & wave_time);

*/

endmodule
