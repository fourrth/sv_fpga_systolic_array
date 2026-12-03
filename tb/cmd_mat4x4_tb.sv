`timescale 1ns / 1ps
module cmd_mat4x4_tb;
  logic clk = 0;
  always #5 clk = ~clk;

  logic rst, start, done;
  logic [7:0] status;
  logic signed [7:0] a [0:15];
  logic signed [7:0] b [0:15];
  logic signed [31:0] result [0:15];

  cmd_mat4x4 dut (
    .clk, .rst, .start,
    .req_a(a), .req_b(b),
    .resp_result(result), .done(done), .status(status)
  );

  task automatic run_case(input int id);
    logic signed [31:0] expected;
    @(posedge clk);
    start = 1;
    @(posedge clk);
    start = 0;
    wait (done);
    @(posedge clk);
    if (status !== 0) $fatal(1, "case %0d: bad status %02x", id, status);
    for (int i = 0; i < 4; i++) begin
      for (int j = 0; j < 4; j++) begin
        expected = 0;
        for (int k = 0; k < 4; k++)
          expected += a[i*4+k] * b[k*4+j];
        if (result[i*4+j] !== expected)
          $fatal(1, "case %0d C[%0d][%0d]=%0d expected %0d", id, i, j, result[i*4+j], expected);
      end
    end
    $display("PASS mat4x4 case %0d", id);
    repeat (2) @(posedge clk);
  endtask

  initial begin
    rst = 1; start = 0;
    repeat (5) @(posedge clk);
    rst = 0;

    // Case 1: identity * [1..16] = [1..16].
    for (int i = 0; i < 16; i++) begin
      a[i] = 0;
      b[i] = i + 1;
    end
    a[0] = 1; a[5] = 1; a[10] = 1; a[15] = 1;
    run_case(1);

    // Case 2: A=1..16, B has first column [1,1,0,0]; check a real product.
    for (int i = 0; i < 16; i++) begin
      a[i] = i + 1;
      b[i] = 0;
    end
    b[0] = 1; b[4] = 1;
    run_case(2);

    // Case 3: signed values.
    for (int i = 0; i < 16; i++) begin
      a[i] = 0;
      b[i] = 0;
    end
    a[0] = -2; a[1] = 3; a[4] = 4; a[5] = -5;
    b[0] = 6; b[1] = 7; b[4] = -8; b[5] = 9;
    run_case(3);

    $display("PASS: all systolic mat4x4 tests");
    $finish;
  end
endmodule
