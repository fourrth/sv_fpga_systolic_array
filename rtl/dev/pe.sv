`timescale 1ns / 1ps
// Systolic processing element: multiply-accumulate and pass A right / B down.
module pe (
  input  logic clk,
  input  logic rst,
  input  logic clear,
  input  logic signed [7:0] a_in,
  input  logic signed [7:0] b_in,
  output logic signed [7:0] a_out,
  output logic signed [7:0] b_out,
  output logic signed [31:0] acc
);
  logic signed [31:0] product;// product is always added to acc, never needs to be kept
  // so we keep it internal. The accumulator is then bound back to itself after the product is added

  always_ff @(posedge clk) begin
    if (rst) begin
      a_out   <= '0;
      b_out   <= '0;
      product <= '0;
      acc     <= '0;
    end else begin
      a_out <= a_in;
      b_out <= b_in;
      if (clear) begin
        product <= '0;
        acc     <= '0;
      end else begin
        product <= a_in * b_in;
        acc     <= acc + product;
      end
    end
  end
endmodule
