set cell_path /media/sf_bcd_project/phase2/nand2_euler

proc draw_layer {layer x1 y1 x2 y2} {
    magic::box $x1 $y1 $x2 $y2
    magic::paint $layer
}

magic::box 0 0 110 130
magic::erase

# Six-lambda active widths accommodate four-lambda contacts with enclosure.
draw_layer nwell 10 56 102 114
draw_layer pdiff 20 82 80 88
draw_layer ndiff 20 40 80 46

# Euler order A, B is shared by the NAND pull-up and pull-down networks.
draw_layer poly 34 30 36 90
draw_layer poly 56 30 58 90
draw_layer poly 33 26 37 34
draw_layer poly 55 26 59 34

# PMOS output terminals, shared VDD terminal, NMOS output and GND terminals.
draw_layer pdc 24 83 28 87
draw_layer pdc 44 83 48 87
draw_layer pdc 72 83 76 87
draw_layer ndc 24 41 28 45
draw_layer ndc 72 41 76 45

# Poly input contacts.
draw_layer pc 33 28 37 32
draw_layer pc 55 28 59 32

# N-well tie to VDD and substrate tie to GND.
draw_layer nsd 90 98 98 106
draw_layer nsc 92 100 96 104
draw_layer psd 12 12 20 20
draw_layer psc 14 14 18 18

# Input pins A and B.
draw_layer m1 31 16 39 34
draw_layer m1 53 16 61 34

# Full-adder gate output pin Y.
draw_layer m1 22 40 30 88
draw_layer m1 70 66 78 88
draw_layer m1 22 66 78 72

# VDD: PMOS source, well tie, and top rail.
draw_layer m1 42 86 50 94
draw_layer m1 42 92 98 98
draw_layer m1 92 92 100 120
draw_layer m1 10 114 102 122

# GND: NMOS source, substrate tie, and bottom rail.
draw_layer m1 70 5 78 46
draw_layer m1 12 5 20 20
draw_layer m1 0 2 100 8

# Labels and ports.
magic::box 31 16 39 22
magic::label A
magic::port A make 1
magic::box 53 16 61 22
magic::label B
magic::port B make 2
magic::box 46 66 54 72
magic::label Y
magic::port Y make 3
magic::box 12 114 20 122
magic::label VDD
magic::port VDD make 4
magic::box 0 2 8 8
magic::label GND
magic::port GND make 5

magic::box 0 0 110 130
magic::drc check
magic::drc catchup
magic::save
puts "Saved SCMOS NAND2 Euler layout: $cell_path.mag"
