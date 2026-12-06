# SPDX-License-Identifier: MIT
#
# The queries that tools/meaning-all.tcl and tools/search-tune.tcl make
# from the index of a site, in four classes: name, typo, prefix, and
# question. The top of tools/meaning-all.tcl tells each class. `made`
# gives the queries of the index that fm::find::load read.

# The typos of the word W: two letters in the other order, a letter less,
# or a letter twice, at places in the middle of the word.
proc typos {w} {
    set L [string length $w]
    set out {}
    set i [expr {$L / 2}]
    lappend out "[string range $w 0 $i-1][string index $w $i+1][string index $w $i][string range $w $i+2 end]"
    set i [expr {$L / 3}]
    lappend out "[string range $w 0 $i-1][string range $w $i+1 end]"
    lappend out "[string range $w 0 $i][string index $w $i][string range $w $i+1 end]"
    lsearch -all -inline -not -exact [lsort -unique $out] $w
}

# The base form of the verb of a description, in lower case.
proc base {v} {
    set v [string tolower $v]
    if {[regexp {^(.*[^aeiou])ies$} $v -> s]} { return ${s}y }
    if {[regexp {^(.*(?:ss|sh|ch|x|z))es$} $v -> s]} { return $s }
    if {[regexp {^(.*[^s])s$} $v -> s]} { return $s }
    return $v
}

# The queries of each class of the index that fm::find::load read: a
# list of the class, the query, and the right page, for each query.
proc made {} {
    set titles {}
    set names {}
    foreach e $fm::find::entries {
        lassign $e kind path anchor title
        set t [string tolower [string trim $title]]
        dict lappend titles $t $path$anchor
        if {$kind in {command subcommand option guide}} { dict set names $t 1 }
    }
    set names [dict keys $names]
    set queries {}
    set seen {}
    foreach e $fm::find::entries {
        lassign $e kind path anchor title line
        if {$kind ni {command subcommand option guide}} { continue }
        set t [string tolower [string trim $title]]
        if {$t eq "" || [llength [lsort -unique [dict get $titles $t]]] != 1 || [dict exists $seen $t]} { continue }
        dict set seen $t 1
        lappend queries name $t $path
        if {$kind eq "guide"} { continue }
        set first [lindex $t 0]
        set more [lrange $t 1 end]
        # The typos change the last part of a name with "::".
        set head ""
        set last $first
        if {[set at [string last :: $first]] >= 0} {
            set head [string range $first 0 $at+1]
            set last [string range $first $at+2 end]
        }
        if {[string length $last] >= 5 && [regexp {^[a-z_]+$} $last]} {
            foreach ty [typos $last] {
                set q [join [concat [list $head$ty] $more] " "]
                if {[dict exists $titles $q]} { continue }
                set near 0
                set L [string length $q]
                foreach other $names {
                    if {$other ne $t && abs([string length $other] - $L) <= 1 && [fm::find::distance $q $other 1] <= 1} { set near 1; break }
                }
                if {!$near} { lappend queries typo $q $path }
            }
        }
        if {[string length $t] >= 6 && $kind ne "option"} {
            set p [string range $t 0 end-1]
            set n 0
            foreach other $names { if {[string first $p $other] == 0} { incr n } }
            if {$n == 1} { lappend queries prefix $p $path }
        }
        # The description: the line of an option, else the line of the guide
        # entry of the page.
        set desc ""
        if {$kind eq "option"} {
            set desc $line
        } else {
            foreach g $fm::find::entries {
                if {[lindex $g 0] eq "guide" && [lindex $g 1] eq $path && [lindex $g 2] eq ""} { set desc [lindex $g 4]; break }
            }
        }
        regsub {[.!?].*$} $desc "" desc
        # A description that starts with a verb in the third person:
        # "Sorts", "Returns", "Gives". "The ..." or "Whether ..." is no
        # question.
        if {[regexp {^([A-Z][a-z]+[^s]s)\s+(.+)$} $desc -> verb obj] && $verb ni {This Its Has Was} && [llength $obj] >= 2} {
            lappend queries question "how do I [base $verb] $obj" $path
        }
    }
    return $queries
}
