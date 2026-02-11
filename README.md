# UVM-Based Functional Verification of Overlapping 101 Sequence Detector FSM
## Project Overview

This project implements the functional verification of a 3-state Mealy FSM that detects the overlapping bit sequence 101.

The verification environment is developed using SystemVerilog and UVM 1.2, following a modular and reusable testbench architecture.

The objective of the project was to:

Verify correct overlapping sequence detection

Apply constrained-random verification techniques

Develop a functional coverage model

Achieve full coverage closure

## Design Description

The DUT is a Mealy Finite State Machine with the following characteristics:

Detects overlapping pattern 101

Outputs dout = 1 upon detection

Supports asynchronous reset

3-state encoding (S0, S1, S2)

Example Overlapping Behavior

Input stream:

1010100


Output:

0010100


Detection occurs twice due to overlapping behavior.

## Verification Architecture

The testbench follows a standard UVM layered architecture:

Sequence – Generates directed and constrained-random stimulus

Sequencer – Controls transaction flow

Driver – Drives DUT inputs via virtual interface

Monitor – Observes DUT signals and collects transactions

Scoreboard – Performs functional checking

Agent – Encapsulates driver, sequencer, and monitor

Environment – Connects agent and scoreboard

Test – Configures and runs the verification flow

Transaction-level communication is implemented using TLM analysis ports.

## Verification Strategy
Stimulus

Directed sequences to enforce 1010100 pattern

Constrained-random input generation

Reset scenarios

Checking

Scoreboard compares expected and observed outputs

Ensures correct overlapping detection

Functional Coverage Model

Implemented covergroups to track:

FSM state coverage

State transition coverage

Detection event coverage

Coverage-driven debugging was performed to identify uncovered bins.

Final Result:

Functional Coverage Achieved: 100%

## Tools & Technologies

SystemVerilog

UVM 1.2

QuestaSim

TCL scripting (run.do)

Functional Coverage

Constrained-Random Verification

## How to Run (Questa / EDA Playground)
Using EDA Playground (Questa)

Run options:

-coverage


run.do file:

run -all
coverage report -details
quit

Using Local Questa
vlog -coverage design.sv testbench.sv
vsim -coverage top
run -all
coverage report -details

## Coverage Closure

Initial runs identified missing transition bins.

Coverage gaps were closed by:

Adding directed stimulus

Refining sequence constraints

Re-running regression

Final coverage achieved:

100% state coverage

100% transition coverage

100% detection coverage
