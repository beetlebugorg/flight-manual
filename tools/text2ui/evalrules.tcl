source lib/text2ui/lex.tcl
source lib/text2ui/rules.tcl
source tools/text2ui/gen.tcl
source tools/text2ui/handset.tcl
set gen::seed 7
foreach m {train test} {
  set ok 0; set n 300; set fails {}
  for {set k 0} {$k < $n} {incr k} {
    set e [gen::example $m]
    set txt [gen::text [lindex $e 0]]
    set p [t2u::progString [t2u::rules::parse $txt]]
    set g [t2u::progString [lindex $e 3]]
    if {$p eq $g} {incr ok} else {lappend fails "$txt\n    got  $p\n    want $g"}
  }
  puts "$m $ok/$n"
  if {$m eq "train"} {foreach f [lrange $fails 0 [lindex $argv 0]] {puts $f}}
}
set ok 0
foreach {t g} $handset {if {[t2u::progString [t2u::rules::parse $t]] eq $g} {incr ok} elseif {[lindex $argv 1] ne ""} {puts "$t\n    got  [t2u::progString [t2u::rules::parse $t]]\n    want $g"}}
puts "hand $ok/[expr {[llength $handset]/2}]"
