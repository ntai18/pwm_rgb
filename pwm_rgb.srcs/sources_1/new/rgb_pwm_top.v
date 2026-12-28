`timescale 1ns / 1ps
// De tai: PWM dieu khien LED RGB (mixing mau) - Board Arty A7-35T, clock 100 MHz
//   sw[0] = 0 : chinh tay. btn[0]/btn[1]/btn[2] tang muc Do/Xanh la/Xanh duong
//   sw[0] = 1 : tu dong chuyen mau (do -> vang -> la -> cyan -> duong -> tim)
//   btn[3]    : reset
//   led[3:0]  : bao che do va kenh mau dang bat

// ---------- Bo phat PWM 8 bit ----------
module pwm_gen (
    input  wire       clk,
    input  wire       rst,
    input  wire       tick,      // nhip dem cua PWM
    input  wire [7:0] cnt,       // bo dem chung 0..255
    input  wire [7:0] duty,      // 0..255
    output reg        pwm
);
    reg [7:0] duty_r;
    always @(posedge clk) begin
        if (rst) begin
            duty_r <= 8'd0;
            pwm    <= 1'b0;
        end else begin
            // chi nap duty moi o cuoi chu ky de tranh nhay LED
            if (tick && cnt == 8'd255) duty_r <= duty;
            pwm <= (cnt < duty_r);
        end
    end
endmodule

// ---------- Chong doi phim + phat 1 xung khi nhan ----------
module debounce #(
    parameter integer COUNT = 1_000_000          // 10 ms
) (
    input  wire clk,
    input  wire rst,
    input  wire btn_in,
    output reg  pulse
);
    reg        s0, s1, state;
    reg [31:0] cnt;
    always @(posedge clk) begin
        s0 <= btn_in;                            // dong bo 2 tang
        s1 <= s0;
        if (rst) begin
            state <= 1'b0; cnt <= 0; pulse <= 1'b0;
        end else begin
            pulse <= 1'b0;
            if (s1 == state) cnt <= 0;
            else if (cnt == COUNT - 1) begin
                state <= s1;
                cnt   <= 0;
                pulse <= s1;                     // chi xung o suon len
            end else cnt <= cnt + 1;
        end
    end
endmodule

// ---------- Module top ----------
module rgb_pwm_top #(
    parameter integer PRESCALE  = 392,           // f_pwm = 100MHz/(392*256) = ~996 Hz
    parameter integer DB_COUNT  = 1_000_000,     // chong doi 10 ms
    parameter integer FADE_DIV  = 500_000        // moi buoc mau 5 ms
) (
    input  wire       CLK100MHZ,
    input  wire [0:0] sw,
    input  wire [3:0] btn,
    output wire       led0_r,
    output wire       led0_g,
    output wire       led0_b,
    output wire [3:0] led
);
    wire clk = CLK100MHZ;

    // dong bo reset va switch vao clock
    reg [1:0] rst_s = 2'b00, mode_s = 2'b00;
    always @(posedge clk) begin
        rst_s  <= {rst_s[0],  btn[3]};
        mode_s <= {mode_s[0], sw[0]};
    end

    // reset khi vua nap chip (16 chu ky) hoac khi nhan btn[3]
    reg [4:0] por = 5'd0;
    always @(posedge clk) if (!por[4]) por <= por + 1'b1;
    wire rst  = rst_s[1] | ~por[4];
    wire mode = mode_s[1];

    // bo chia tan cho PWM
    reg [31:0] pre;
    wire tick = (pre == PRESCALE - 1);
    always @(posedge clk)
        if (rst || tick) pre <= 0;
        else             pre <= pre + 1;

    reg [7:0] cnt;
    always @(posedge clk)
        if (rst)       cnt <= 8'd0;
        else if (tick) cnt <= cnt + 8'd1;

    // ----- Che do chinh tay: 5 muc 0,32,64,96,128 (toi da ~50% cho do choi) -----
    wire [2:0] p;
    genvar i;
    generate
        for (i = 0; i < 3; i = i + 1) begin : g_db
            debounce #(.COUNT(DB_COUNT)) u_db (
                .clk(clk), .rst(rst), .btn_in(btn[i]), .pulse(p[i]));
        end
    endgenerate

    reg [2:0] lv_r, lv_g, lv_b;
    always @(posedge clk) begin
        if (rst) begin
            lv_r <= 0; lv_g <= 0; lv_b <= 0;
        end else if (!mode) begin
            if (p[0]) lv_r <= (lv_r == 4) ? 3'd0 : lv_r + 3'd1;
            if (p[1]) lv_g <= (lv_g == 4) ? 3'd0 : lv_g + 3'd1;
            if (p[2]) lv_b <= (lv_b == 4) ? 3'd0 : lv_b + 3'd1;
        end
    end

    // ----- Che do tu dong: 6 doan chuyen mau -----
    reg [31:0] fdiv;
    reg [2:0]  phase;
    reg [7:0]  step;                              // 0..127
    always @(posedge clk) begin
        if (rst) begin
            fdiv <= 0; phase <= 0; step <= 0;
        end else if (mode) begin
            if (fdiv == FADE_DIV - 1) begin
                fdiv <= 0;
                if (step == 8'd127) begin
                    step  <= 0;
                    phase <= (phase == 3'd5) ? 3'd0 : phase + 3'd1;
                end else step <= step + 8'd1;
            end else fdiv <= fdiv + 1;
        end
    end

    reg [7:0] ar, ag, ab;
    always @* begin
        case (phase)
            3'd0:    begin ar = 8'd128;        ag = step;          ab = 8'd0;          end
            3'd1:    begin ar = 8'd128 - step; ag = 8'd128;        ab = 8'd0;          end
            3'd2:    begin ar = 8'd0;          ag = 8'd128;        ab = step;          end
            3'd3:    begin ar = 8'd0;          ag = 8'd128 - step; ab = 8'd128;        end
            3'd4:    begin ar = step;          ag = 8'd0;          ab = 8'd128;        end
            default: begin ar = 8'd128;        ag = 8'd0;          ab = 8'd128 - step; end
        endcase
    end

    wire [7:0] duty_r = mode ? ar : {lv_r, 5'd0};
    wire [7:0] duty_g = mode ? ag : {lv_g, 5'd0};
    wire [7:0] duty_b = mode ? ab : {lv_b, 5'd0};

    pwm_gen u_r (.clk(clk), .rst(rst), .tick(tick), .cnt(cnt), .duty(duty_r), .pwm(led0_r));
    pwm_gen u_g (.clk(clk), .rst(rst), .tick(tick), .cnt(cnt), .duty(duty_g), .pwm(led0_g));
    pwm_gen u_b (.clk(clk), .rst(rst), .tick(tick), .cnt(cnt), .duty(duty_b), .pwm(led0_b));

    assign led = {mode, |duty_b, |duty_g, |duty_r};
endmodule
