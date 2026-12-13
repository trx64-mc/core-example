// SPDX-License-Identifier: GPL-3.0-or-later
// Cartridge cache. The machine asks for an 8-byte line on mem_clk (rom_a[21:3],
// ack follows the req toggle). The image sits in DDR2 at byte 0x01000000, up to
// 4 MiB, placed there by the app. One c_* read is 16 bytes and fills two asks.
// 256 direct-mapped lines. Hits stay on mem_clk. A miss crosses to ui_clk.
`timescale 1ns / 1ps
module md_cart (
    input  wire         mem_clk,
    input  wire         mem_rst,
    input  wire         live,            // 0 while the app replaces the image: tags are cleared, no new fill starts
    input  wire         rom_req,
    output reg          rom_ack = 1'b0,
    input  wire [21:3]  rom_a,
    output reg  [63:0]  rom_q = 64'd0,

    input  wire         ui_clk,
    input  wire         ui_rst,
    output reg  [26:0]  c_addr = 27'd0,
    output reg  [2:0]   c_cmd = 3'd0,
    output reg          c_en = 1'b0,
    input  wire         c_rdy,
    input  wire         c_rd_valid,
    input  wire [127:0] c_rd_data,
    output wire [127:0] c_wdf_data,
    output wire [15:0]  c_wdf_mask,
    output wire         c_wdf_wren
);
    assign c_wdf_data = 128'd0;
    assign c_wdf_mask = 16'hFFFF;
    assign c_wdf_wren = 1'b0;

    // byte 0x01000000 as a count of 16-bit words
    localparam [26:0] CART = 27'h00800000;

    (* ram_style = "block" *) reg [127:0] lines [0:255];
    (* ram_style = "block" *) reg [10:0]  tags [0:255];
    integer ti;
    initial for (ti = 0; ti < 256; ti = ti + 1) tags[ti] = 11'd0;

    reg [127:0] line_q = 128'd0;
    reg [10:0]  tag_q = 11'd0;
    reg [21:3]  hold_a = 19'd0;
    reg [1:0]   st = 2'd0;
    reg         miss_t = 1'b0;
    reg [8:0]   clr = 9'd0;

    // 68000 word {first byte, second byte}. DDR lanes are little-endian bytes.
    function [63:0] be64;
        input [63:0] raw;
        begin
            be64 = {raw[55:48], raw[63:56], raw[39:32], raw[47:40],
                    raw[23:16], raw[31:24], raw[7:0],   raw[15:8]};
        end
    endfunction

    // ui_clk answers a miss: done_t toggles, done_d holds the 16 bytes
    reg         done_t = 1'b0;
    reg [127:0] done_d = 128'd0;
    (* ASYNC_REG = "TRUE" *) reg [1:0] done_s = 2'b00;

    always @(posedge mem_clk) begin
        done_s <= {done_s[0], done_t};
        if (mem_rst || !live) begin
            // Finish a fill that already crossed to ui_clk, then wipe every tag. A new image must not hit a line of the previous one.
            if (mem_rst || st != 2'd3) begin
                st <= 2'd0;
                rom_ack <= rom_req;
                if (clr != 9'd256) begin
                    tags[clr[7:0]] <= 11'd0;
                    clr <= clr + 9'd1;
                end
            end else if (done_s[1] == miss_t) begin
                lines[hold_a[11:4]] <= done_d;
                tags[hold_a[11:4]] <= {1'b1, hold_a[21:12]};
                rom_ack <= rom_req;
                st <= 2'd0;
                clr <= 9'd0;
            end
        end else begin
            clr <= 9'd0;
            case (st)
            2'd0: if (rom_req != rom_ack) begin
                hold_a <= rom_a;
                st <= 2'd1;
            end
            2'd1: begin
                line_q <= lines[hold_a[11:4]];
                tag_q <= tags[hold_a[11:4]];
                st <= 2'd2;
            end
            2'd2: if (tag_q[10] && tag_q[9:0] == hold_a[21:12]) begin
                rom_q <= be64(hold_a[3] ? line_q[127:64] : line_q[63:0]);
                rom_ack <= rom_req;
                st <= 2'd0;
            end else begin
                miss_t <= ~miss_t;
                st <= 2'd3;
            end
            2'd3: if (done_s[1] == miss_t) begin
                lines[hold_a[11:4]] <= done_d;
                tags[hold_a[11:4]] <= {1'b1, hold_a[21:12]};
                rom_q <= be64(hold_a[3] ? done_d[127:64] : done_d[63:0]);
                rom_ack <= rom_req;
                st <= 2'd0;
            end
            default: st <= 2'd0;
            endcase
        end
    end

    (* ASYNC_REG = "TRUE" *) reg [2:0] miss_s = 3'b000;
    reg         miss_seen = 1'b0;
    reg         busy = 1'b0;
    reg [21:4]  ui_line = 18'd0;
    always @(posedge ui_clk) begin
        miss_s <= {miss_s[1:0], miss_t};
        if (ui_rst) begin
            c_en <= 1'b0;
            busy <= 1'b0;
            miss_seen <= 1'b0;
        end else begin
            if (c_en && c_rdy) c_en <= 1'b0;
            if (!busy && miss_s[2] != miss_seen) begin
                miss_seen <= miss_s[2];
                ui_line <= hold_a[21:4];
                c_addr <= CART + {6'd0, hold_a[21:4], 3'b000};
                c_cmd <= 3'b001;
                c_en <= 1'b1;
                busy <= 1'b1;
            end else if (busy && c_rd_valid) begin
                done_d <= c_rd_data;
                done_t <= ~done_t;
                busy <= 1'b0;
            end
        end
    end
endmodule
