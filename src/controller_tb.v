// Testbench: reads the CSV files, drives the controller, writes the results.
// Run from the project folder, because the file paths are relative.
`timescale 1ns/1ps

module controller_tb;
    reg  clk = 0;
    reg  reset = 1, enable = 0, input_a = 0, input_b = 0;
    wire y;

    controller dut (.clk(clk), .reset(reset), .enable(enable),
                    .input_a(input_a), .input_b(input_b), .y(y));

    always #5 clk = ~clk;                  // 10 ns period

    // Current CSV row
    reg [63:0] id;                         // case_id, kept as text
    reg [7:0]  val [1:5];                  // first character of each value field
    integer    len [1:5];                  // length of each value field

    integer tt_file, val_file;
    integer checked = 0, passed = 0, failed = 0, rejected = 0;

    // Observed results for the named validation cases
    reg         t08_y = 1'bx;
    reg         s01_rejected = 0, s02_rejected = 0;
    reg [127:0] s01_field = "", s01_why = "", s02_field = "", s02_why = "";
    reg         before_edge, after_edge;

    function [127:0] field_name(input integer i);
        case (i)
            1: field_name = "reset";
            2: field_name = "enable";
            3: field_name = "input_a";
            4: field_name = "input_b";
            default: field_name = "expected_output";
        endcase
    endfunction

    function is_bit(input integer i);      // exactly "0" or "1"
        is_bit = (len[i] == 1) && (val[i] == "0" || val[i] == "1");
    endfunction

    // Read one line and split it at the commas. got = 0 for a blank line.
    task read_row(input integer fd, output got);
        integer c, f, i;
        begin
            id = 0; f = 0; got = 0;
            for (i = 1; i <= 5; i = i + 1) begin val[i] = 0; len[i] = 0; end
            c = $fgetc(fd);
            while (c != -1 && c != 10) begin           // 10 = newline
                if (c == ",") begin f = f + 1; got = 1; end
                else if (c != 13) begin                // 13 = carriage return
                    got = 1;
                    if (f == 0) id = {id[55:0], c[7:0]};
                    else if (f <= 5) begin
                        if (len[f] == 0) val[f] = c[7:0];
                        len[f] = len[f] + 1;
                    end
                end
                c = $fgetc(fd);
            end
        end
    endtask

    task run_file(input [255:0] path, input is_practice);
        integer fd, i, bad;
        reg got, expected;
        reg [127:0] why;
        begin
            fd = $fopen(path, "r");
            if (fd == 0) begin $display("ERROR: cannot open %0s", path); $finish; end
            read_row(fd, got);                         // header line
            while (!$feof(fd)) begin
                read_row(fd, got);
                if (got) begin
                    bad = 0;
                    for (i = 4; i >= 1; i = i - 1)     // inputs first
                        if (!is_bit(i)) bad = i;
                    if (bad == 0 && !is_bit(5)) bad = 5;

                    if (bad != 0) begin                // never substitute a value
                        if (len[bad] == 0) why = "is empty";
                        else               why = "is not 0 or 1";
                        rejected = rejected + 1;
                        $display("%0s  REJECTED: %0s %0s", id, field_name(bad), why);
                        if (id == "S01") begin s01_rejected = 1; s01_field = field_name(bad); s01_why = why; end
                        if (id == "S02") begin s02_rejected = 1; s02_field = field_name(bad); s02_why = why; end
                    end else begin
                        @(negedge clk);                // bit 0 of "0"/"1" is the value
                        reset   = val[1][0];  enable  = val[2][0];
                        input_a = val[3][0];  input_b = val[4][0];
                        expected = val[5][0];
                        @(posedge clk); #1;
                        checked = checked + 1;
                        if (y === expected) passed = passed + 1;
                        else                failed = failed + 1;
                        $display("%0s  reset=%b enable=%b a=%b b=%b | expected=%b observed=%b | %0s",
                                 id, reset, enable, input_a, input_b, expected, y,
                                 (y === expected) ? "PASS" : "FAIL");
                        if (is_practice)
                            $fdisplay(tt_file, "%0s,%b,%b,%b,%b,%b,%b,%0s",
                                      id, reset, enable, input_a, input_b, expected, y,
                                      (y === expected) ? "PASS" : "FAIL");
                        if (id == "T08") t08_y = y;
                    end
                end
            end
            $fclose(fd);
        end
    endtask

    initial begin
        $dumpfile("outputs/dump.vcd");
        $dumpvars(0, controller_tb);
        tt_file  = $fopen("outputs/truth_table.csv", "w");
        val_file = $fopen("outputs/validation_results.csv", "w");
        $fdisplay(tt_file, "case_id,reset,enable,input_a,input_b,expected_output,observed_output,result");

        $display("--- Practice data ---");
        run_file("inputs/practice-data.csv", 1);
        $display("--- Synthetic invalid rows ---");
        run_file("inputs/synthetic-cases.csv", 0);

        $display("--- Clock/reset check ---");
        @(negedge clk); reset = 0; enable = 1; input_a = 1; input_b = 1;
        @(posedge clk); #1;
        @(negedge clk); reset = 1;                     // between clock edges
        #2; before_edge = y;
        @(posedge clk); #1; after_edge = y;
        $display("reset=1, before the rising edge: y=%b (expected 1)", before_edge);
        $display("reset=1, after the rising edge:  y=%b (expected 0)", after_edge);

        $fdisplay(val_file, "test_id,test_case,expected,observed,pass_fail,evidence");
        $fdisplay(val_file, "T01,Normal input,y=1 for case T08,y=%b,%0s,sim_log.txt line T08",
                  t08_y, (t08_y === 1'b1) ? "PASS" : "FAIL");
        $fdisplay(val_file, "T02,Missing or empty input,row rejected,%0s %0s %0s,%0s,sim_log.txt line S01",
                  s01_rejected ? "row rejected:" : "row not rejected", s01_field, s01_why,
                  s01_rejected ? "PASS" : "FAIL");
        $fdisplay(val_file, "T03,Constraint violation,row rejected,%0s %0s %0s,%0s,sim_log.txt line S02",
                  s02_rejected ? "row rejected:" : "row not rejected", s02_field, s02_why,
                  s02_rejected ? "PASS" : "FAIL");
        $fdisplay(val_file, "T04,Synchronous reset (added case),y=1 before edge and 0 after,y=%b before edge and %b after,%0s,sim_log.txt clock/reset check",
                  before_edge, after_edge,
                  (before_edge === 1'b1 && after_edge === 1'b0) ? "PASS" : "FAIL");
        $fclose(tt_file); $fclose(val_file);

        $display("SUMMARY: %0d valid rows checked, %0d passed, %0d failed, %0d rejected",
                 checked, passed, failed, rejected);
        $finish(0);
    end
endmodule
