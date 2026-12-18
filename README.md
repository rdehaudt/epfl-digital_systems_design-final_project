Final project submission for the *Digital Systems Design* course at EPFL
==============================================================

This repository shows the final project submission to the EPFL's *Digital Systems Design* course, realized in collaboration with **Mr. Chengzhi Li** during 2025's fall semester.

The aim of this project was to design the Pong game with a Mandelbrot background on FPGA. Code has been compiled into a bitstream (`.bit`) file before being uploaded and tested into a Pynq-Z2 board.

Project parameters
------------------

- Source code HDL : VHDL
- Used software : Vivado (2020.2)
- Targeted hardware : Pynq-Z2 board

Project steps
-------------

The following sequential build steps were involved : 

- VGA's controller handling : enable displaying an image on the underlying VGA screen.
- Background frame buffer definition : dimensioning of an existing IP to create a memory that stores pixels.
- Pong game's controller definition : several FSMs communicating together to control the states of the game, the plate and the ball.
- Mandelbrot Background computation : using fixed-point arithmetic, perform computation of the fractal to determine pixels' RGB, whether they belong to the Mandelbrot or not.
- Extra features added : Increase of velocity, random generation of obstacles.