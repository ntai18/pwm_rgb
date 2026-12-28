`timescale 1ns / 1ps
// Testbench: rut ngan cac bo dem de mo phong nhanh
module tb_rgb_pwm;
    reg clk = 0;
    reg [0:0] sw  = 0;
    reg [3:0] btn = 0;
    wire r, g, b;
    wire [3:0] led;
    integer errors = 0;

    always #5 clk = ~clk;                        // 100 MHz

    rgb_pwm_top #(.PRESCALE(2), .DB_COUNT(4), .FADE_DIV(2048)) dut (
        .CLK100MHZ(clk), .sw(sw), .btn(btn),
        .led0_r(r), .led0_g(g), .led0_b(b), .led(led));

    task press(input integer n);
        begin
            btn[n] = 1; repeat (20) @(posedge clk);
            btn[n] = 0; repeat (20) @(posedge clk);
        end
    endtask

    // dem so chu ky muc cao trong 1 chu ky PWM (2*256 = 512 clock)
    task check(input integer er, input integer eg, input integer eb);
        integer k, hr, hg, hb;
        begin
            repeat (1100) @(posedge clk);        // cho duty moi duoc nap
            hr = 0; hg = 0; hb = 0;
            for (k = 0; k < 512; k = k + 1) begin
                @(negedge clk);
                hr = hr + r; hg = hg + g; hb = hb + b;
            end
            $display("duty do=%0d/256  la=%0d/256  duong=%0d/256", hr/2, hg/2, hb/2);
            if (hr != er*2 || hg != eg*2 || hb != eb*2) begin
                errors = errors + 1;
                $display("  SAI, mong doi %0d %0d %0d", er, eg, eb);
            end
        end
    endtask

    initial begin
        repeat (40) @(posedge clk);
        check(0, 0, 0);
        press(0);                    check(32, 0, 0);
        press(0); press(1);          check(64, 32, 0);
        press(2); press(2); press(2); press(2);
                                     check(64, 32, 128);
        press(2);                    check(64, 32, 0);     // quay vong ve 0
        press(3);                    check(0, 0, 0);       // reset

        sw = 1;                                            // che do tu dong
        repeat (2048*128*6) @(posedge clk);
        $display("che do tu dong: phase=%0d step=%0d", dut.phase, dut.step);

        if (errors == 0) $display("KET QUA: PASS");
        else             $display("KET QUA: FAIL (%0d loi)", errors);
        $finish;
    end
endmodule
