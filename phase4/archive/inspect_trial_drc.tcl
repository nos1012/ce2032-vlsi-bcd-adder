path search +.
load full_adder_sized_trial
drc check
drc catchup
box 0 0 1200 300
puts "DRC_ERRORS: [drc listall why]"
drc count total
quit -noprompt
