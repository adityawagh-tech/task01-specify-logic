# Task 01: Specify Logic (Digital Controller, VLSI Design Internship)

## 1. Summary
The truth table below comes from `practice-data.csv`. The output is 1 only when reset is off and `enable`, `input_a` and `input_b` are all 1.

**Y = reset' · enable · input_a · input_b**

## 2. Input data checks (done before writing the logic)
- 16 records, 6 fields: `case_id, reset, enable, input_a, input_b, expected_output`
- No empty cells, no duplicate `case_id`, all values are 0 or 1
- All 16 combinations of the four inputs are present
- The data dictionary gives no reset polarity, clock or timing information, so section 4 records assumptions

## 3. Truth table
Y is the value after the next rising clock edge. `case_id` is kept as text.

| case_id | reset | enable | input_a | input_b | Y |
|---|:-:|:-:|:-:|:-:|:-:|
| T01 | 0 | 0 | 0 | 0 | 0 |
| T02 | 0 | 0 | 0 | 1 | 0 |
| T03 | 0 | 0 | 1 | 0 | 0 |
| T04 | 0 | 0 | 1 | 1 | 0 |
| T05 | 0 | 1 | 0 | 0 | 0 |
| T06 | 0 | 1 | 0 | 1 | 0 |
| T07 | 0 | 1 | 1 | 0 | 0 |
| T08 | 0 | 1 | 1 | 1 | **1** |
| T09 | 1 | 0 | 0 | 0 | 0 |
| T10 | 1 | 0 | 0 | 1 | 0 |
| T11 | 1 | 0 | 1 | 0 | 0 |
| T12 | 1 | 0 | 1 | 1 | 0 |
| T13 | 1 | 1 | 0 | 0 | 0 |
| T14 | 1 | 1 | 0 | 1 | 0 |
| T15 | 1 | 1 | 1 | 0 | 0 |
| T16 | 1 | 1 | 1 | 1 | 0 |

## 4. Clock and reset assumptions
1. One clock, `clk`. Y is registered and changes only on the rising edge.
2. `reset` is active-high. T08 gives 1 with `reset = 0`, and every row with `reset = 1` gives 0.
3. `reset` is synchronous: it takes effect at the next rising edge.
4. `reset` has priority over all other inputs.
5. `enable = 0` forces Y to 0. It does not hold the previous value.
6. Inputs are stable at the rising edge. The testbench changes them on the falling edge.
7. The 10 ns clock period is a simulation choice, not a timing claim.

### Input constraints
- Every value field must be present.
- Every value must be exactly 0 or 1.
- A row that breaks either rule is rejected. No value is filled in for it.

## 5. Validation
`test_id` (from the validation template) is separate from `case_id` (from the practice data).

| test_id | Case | Input | Expected | Observed | Result | Evidence |
|---|---|---|---|---|---|---|
| T01 | Normal input | case T08 | Y = 1 | Y = 1 | PASS | `sim_log.txt`, T08 |
| T02 | Missing input | synthetic S01, `input_a` empty | row rejected | rejected: input_a is empty | PASS | `sim_log.txt`, S01 |
| T03 | Constraint violation | synthetic S02, `input_b = 2` | row rejected | rejected: input_b is not 0 or 1 | PASS | `sim_log.txt`, S02 |
| T04 | Synchronous reset (added) | `reset` raised between edges while Y = 1 | 1 before edge, 0 after | 1 before edge, 0 after | PASS | `sim_log.txt`, waveform |

All 16 practice rows match their `expected_output` (16 passed, 0 failed).

To check that the testbench can catch a fault, the reset condition was removed from a temporary copy of the design. Case T16 and test T04 then failed.

![waveform](outputs/waveform.png)

## 6. Workflow: original to output
1. The supplied CSV files are kept unchanged in `inputs/`.
2. `synthetic-cases.csv` was added with two invalid rows, labelled synthetic (S01, S02).
3. `controller_tb.v` reads each row, checks the fields and applies valid rows to `controller.v`.
4. It writes `truth_table.csv` (practice data plus `observed_output` and `result`) and `validation_results.csv` (the filled template, plus test T04).

## 7. Files
| Path | Kind |
|---|---|
| `inputs/practice-data.csv`, `data-dictionary.csv`, `validation-template.csv` | Supplied inputs |
| `inputs/synthetic-cases.csv` | Synthetic input |
| `src/controller.v`, `src/controller_tb.v` | Design and testbench |
| `outputs/truth_table.csv` | Main output |
| `outputs/validation_results.csv`, `sim_log.txt`, `waveform.png`, `dump.vcd` | Evidence |
| `tools/plot_waveform.py` | Draws the waveform from `dump.vcd` |

## 8. How to reproduce
Tool: Icarus Verilog 12.0. Run these from the project folder:
```
iverilog -o sim src/controller.v src/controller_tb.v
vvp sim > outputs/sim_log.txt
```
Optional waveform image (needs Python and Matplotlib): `python tools/plot_waveform.py`

## 9. Limitations
- The data is a fictional practice case; `input_a` and `input_b` have no defined physical meaning.
- RTL simulation only: no synthesis, timing analysis or hardware test.
- Y is unknown until the first rising clock edge.
- No synchronizers for asynchronous inputs.
- The CSV reader handles simple comma-separated files (no quoted fields) and `case_id` up to 8 characters.

## 10. AI assistance
The code and documentation were prepared with help from an AI assistant (Claude).
