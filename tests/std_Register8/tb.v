module tb;
  reg [7:0] d;
  reg w, r;
  wire [7:0] o;
  integer errors;
  integer i;
  reg [7:0] pattern;

  std_Register8 dut (
    .D0(d[0]), .D1(d[1]), .D2(d[2]), .D3(d[3]),
    .D4(d[4]), .D5(d[5]), .D6(d[6]), .D7(d[7]),
    .W(w), .R(r),
    .O0(o[0]), .O1(o[1]), .O2(o[2]), .O3(o[3]),
    .O4(o[4]), .O5(o[5]), .O6(o[6]), .O7(o[7])
  );

  task check(input [7:0] expected, input [191:0] label);
    begin
      #1;
      if (o !== expected) begin
        errors = errors + 1;
        $display("FAIL %0s: expected %h (%b), got %h (%b)", label, expected, expected, o, o);
      end
    end
  endtask

  initial begin
    errors = 0;

    // Reset state: latch closed (W=0), read enabled (R=1)
    d = 8'h00; w = 0; r = 1;
    check(8'h00, "reset state");

    // Hold test on initial zero state when W=0 and D changes
    d = 8'hFF;
    check(8'h00, "hold zero while W=0");

    // Load 0xAA while W=1 (transparent write)
    d = 8'hAA; w = 1;
    check(8'hAA, "write 0xAA");

    // Close the latch, then change D: output must hold 0xAA
    w = 0;
    #1 d = 8'h55;
    check(8'hAA, "hold 0xAA after close");

    // Read gate: R=0 forces outputs to 0x00 while keeping internal state
    r = 0;
    check(8'h00, "read gated off");
    r = 1;
    check(8'hAA, "read gated on, 0xAA kept");

    // Reopen: output should follow new D (0x55)
    w = 1;
    check(8'h55, "reopen follows 0x55");

    // Transparent follow while open: 0x00 and 0xFF
    d = 8'h00;
    check(8'h00, "transparent write 0x00");
    d = 8'hFF;
    check(8'hFF, "transparent write 0xFF");

    // Close latch and verify 0xFF holds against 0x00
    w = 0;
    #1 d = 8'h00;
    check(8'hFF, "hold 0xFF after close");

    // Walking 1s across all 8 bits: load, close, invert D, verify hold
    for (i = 0; i < 8; i = i + 1) begin
      pattern = 8'h01 << i;
      w = 1;
      d = pattern;
      check(pattern, "walking 1 load");

      w = 0;
      #1 d = ~pattern;
      check(pattern, "walking 1 hold");

      r = 0;
      check(8'h00, "walking 1 read off");
      r = 1;
      check(pattern, "walking 1 read on");
    end

    if (errors == 0) $display("PASS: Register8");
    else $fatal(1, "%0d failures", errors);
    $finish;
  end
endmodule
