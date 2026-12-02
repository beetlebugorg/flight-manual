# Counts the words of a file and prints the most common words.
set f [open [lindex $argv end]]
set count [dict create]
foreach w [regexp -all -inline {\w+} [read $f]] { dict incr count $w }
close $f
foreach {w n} [lrange [lsort -stride 2 -index 1 -integer -decreasing $count] 0 19] { puts "$w $n" }
