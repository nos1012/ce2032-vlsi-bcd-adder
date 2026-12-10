set phase2_dir .
set gate_pitch 130
set net_pitch 10
set net_start_y 160
set route_end_x 1180

path search +$phase2_dir
proc draw_layer {layer x1 y1 x2 y2} {
    magic::box $x1 $y1 $x2 $y2
    magic::paint $layer
}

magic::box 0 0 1200 300
magic::erase

# Place nine instances of the custom, DRC-clean SCMOS NAND2 Euler tile.
for {set i 0} {$i < 9} {incr i} {
    set x [expr {$i * $gate_pitch}]
    magic::box $x 0 $x 0
    if {$i == 5} {
        magic::getcell nand2_u6_trial child 0 0
    } elseif {$i == 7} {
        magic::getcell nand2_u8_trial child 0 0
    } else {
        magic::getcell nand2_euler child 0 0
    }
}

# Join each gate's local power rails across the row.
draw_layer m1 0 114 $route_end_x 122
draw_layer m1 0 2 $route_end_x 8

set nets {A B CI NAB NA_NAB NB_NAB P NPCI NP_NPCI NCI_NPCI S CO}
set endpoints {
    A 0 A
    A 1 A
    B 0 B
    B 2 B
    CI 4 B
    CI 6 A
    NAB 0 Y
    NAB 1 B
    NAB 2 A
    NAB 8 A
    NA_NAB 1 Y
    NA_NAB 3 A
    NB_NAB 2 Y
    NB_NAB 3 B
    P 3 Y
    P 4 A
    P 5 A
    NPCI 4 Y
    NPCI 5 B
    NPCI 6 B
    NPCI 8 B
    NP_NPCI 5 Y
    NP_NPCI 7 A
    NCI_NPCI 6 Y
    NCI_NPCI 7 B
    S 7 Y
    CO 8 Y
}

# Each signal has its own M3 trunk; non-shared M2 access columns remain separated.
set net_index 0
foreach net $nets {
    set bus_y [expr {$net_start_y + $net_index * $net_pitch}]
    draw_layer m3 0 [expr {$bus_y - 3}] $route_end_x [expr {$bus_y + 3}]
    magic::box 10 [expr {$bus_y - 3}] 20 [expr {$bus_y + 3}]
    magic::paint m3
    magic::label $net

    foreach {endpoint_net gate pin} $endpoints {
        if {$endpoint_net ne $net} {
            continue
        }

        set cell_x [expr {$gate * $gate_pitch}]
        if {$pin eq "A"} {
            set access_x [expr {$cell_x + 28}]
            set pin_y 19
            draw_layer m1 [expr {$cell_x + 24}] 15 [expr {$cell_x + 40}] 23
        } elseif {$pin eq "B"} {
            set access_x [expr {$cell_x + 62}]
            set pin_y 19
            draw_layer m1 [expr {$cell_x + 59}] 15 [expr {$cell_x + 65}] 23
        } else {
            set access_x [expr {$cell_x + 50}]
            set pin_y 69
            if {$gate == 7} {
                set pin_y 76
                draw_layer m1 [expr {$access_x - 4}] 66 [expr {$access_x + 4}] 80
            }
        }

        draw_layer via [expr {$access_x - 2}] [expr {$pin_y - 2}] \
            [expr {$access_x + 2}] [expr {$pin_y + 2}]
        draw_layer m2 [expr {$access_x - 3}] [expr {$pin_y - 3}] \
            [expr {$access_x + 3}] [expr {$bus_y + 3}]
        draw_layer via2 [expr {$access_x - 2}] [expr {$bus_y - 2}] \
            [expr {$access_x + 2}] [expr {$bus_y + 2}]
    }

    incr net_index
}

# External interface labels and ports.
set port_number 1
foreach net {A B CI} {
    set bus_y [expr {$net_start_y + [lsearch $nets $net] * $net_pitch}]
    magic::box 0 [expr {$bus_y - 3}] 8 [expr {$bus_y + 3}]
    magic::paint m3
    magic::label $net
    magic::port $net make $port_number
    incr port_number
}

foreach net {S CO} {
    set bus_y [expr {$net_start_y + [lsearch $nets $net] * $net_pitch}]
    magic::box [expr {$route_end_x - 8}] [expr {$bus_y - 3}] \
        $route_end_x [expr {$bus_y + 3}]
    magic::paint m3
    magic::label $net
    magic::port $net make $port_number
    incr port_number
}

magic::box 10 114 18 122
magic::paint m1
magic::label VDD
magic::port VDD make $port_number
incr port_number
magic::box 0 2 8 8
magic::paint m1
magic::label GND
magic::port GND make $port_number

magic::box 0 0 1200 300
magic::drc check
magic::drc catchup
magic::save
puts "Saved SCMOS Full Adder layout with nine NAND2 instances."
