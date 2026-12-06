# SPDX-License-Identifier: MIT
#
# The ztk code of a tree (t2t::emit), and the tree of such code
# (t2t::parse), for the round trip of text to UI for complex windows.
#
# The emitter writes one canonical script for each tree. The path of a
# node is the path of its parent, a short name of its kind, and its
# place among the children of the parent (.tb1.b2 is the second child
# of the toolbar at the first place of the window). So the parser reads
# the kind of a frame from its path. Columns use pack with -side top and
# bottom, rows pack with -side left and right, a form uses grid, tabs
# and splits use add, and menus use add cascade and add command.
#
# The parser splits the script into commands with info complete and
# reads each command as a list. It runs no command. It accepts each
# script of the emitter, and the same script with other values of the
# options: so an edit of a text in the code gives the edited tree.

namespace eval t2t {
    variable shortOf {col c row r group g tabs nb tab t split sp toolbar tb
        form f buttons bb button b label l entry e password pw
        checkbutton cb radiobutton rb scale sc combobox co spinbox sb
        progressbar pb listbox lb text tx canvas cv separator sep}
    variable kindOfShort {}
    foreach {k s} $shortOf {dict set kindOfShort $s $k}
    unset k s
    # The leaves that keep their own width in a column.
    variable narrow {button label checkbutton radiobutton}
}

# ---------------------------------------------------------------------
# The emitter

proc t2t::emit {tree} {
    variable vars 0
    variable radioOn
    variable stubs {}
    unset -nocomplain radioOn
    set tree [canon $tree]
    lassign [parts $tree] kind opts kids
    if {$kind ne "window"} {error "the root of a tree is a window"}
    set lines {}
    if {[dict exists $opts -t]} {lappend lines "wm title . [list [dict get $opts -t]]"}
    set body {}
    foreach c $kids {
        if {[lindex $c 0] eq "menubar"} {
            lappend lines {*}[emitMenubar $c]
        } else {
            lappend body $c
        }
    }
    lappend lines {*}[emitChildren window "" $body]
    join [concat [dict keys $stubs] $lines] \n
}

# The commands of the children of a node at path p (with no trailing
# dot; "" is the window).
proc t2t::emitChildren {kind p kids {align left}} {
    variable shortOf; variable colKinds; variable rowKinds
    set lines {}
    set paths {}
    set i 0
    foreach c $kids {
        incr i
        set ck [lindex $c 0]
        set cp $p.[dict get $shortOf $ck]$i
        lappend paths $cp
        lappend lines {*}[emitNode $c $cp $kind]
    }
    set dir [expr {$kind in $rowKinds ? "row" : "col"}]
    switch -- $kind {
        form {
            set i 0
            foreach c $kids cp $paths {
                incr i
                set lp $p.l$i
                lappend lines "ttk::label $lp -text [list [opt $c -t]]"
                lappend lines "grid $lp $cp -sticky we -padx 4 -pady 2"
            }
            lappend lines "grid columnconfigure $p 1 -weight 1"
            return $lines
        }
        tabs {
            foreach c $kids cp $paths {
                lappend lines "$p add $cp -text [list [opt $c -t]]"
            }
            return $lines
        }
        split {
            set n [llength $kids]
            set i 0
            foreach cp $paths {
                incr i
                lappend lines [expr {$i == $n ? "$p add $cp -weight 1" : "$p add $cp"}]
            }
            return $lines
        }
    }
    set win [expr {$p eq "" ? "." : $p}]
    set packs {}
    set ends {}
    foreach c $kids cp $paths {
        set place [opt $c -place start]
        set line [packLine $c $cp $dir $place]
        if {$kind eq "buttons" && $align eq "right"} {
            lappend ends "pack $cp -side right -padx 4 -pady 4"
        } elseif {$place eq "end"} {
            lappend ends $line
        } else {
            lappend packs $line
        }
    }
    concat $lines $packs [lreverse $ends]
}

# The pack command of a child.
proc t2t::packLine {c cp dir place} {
    variable narrow
    set ck [lindex $c 0]
    if {$dir eq "col"} {
        set side [expr {$place eq "end" ? "bottom" : "top"}]
        if {$place eq "fill"} {
            return "pack $cp -side $side -fill both -expand 1 -padx 8 -pady 4"
        }
        if {$ck eq "buttons" && [opt $c -align] eq "center"} {
            return "pack $cp -side $side -anchor center -padx 8 -pady 4"
        }
        if {$ck in $narrow} {return "pack $cp -side $side -anchor w -padx 8 -pady 4"}
        return "pack $cp -side $side -fill x -padx 8 -pady 4"
    }
    set side [expr {$place eq "end" ? "right" : "left"}]
    if {$place eq "fill"} {
        return "pack $cp -side $side -fill both -expand 1 -padx 4 -pady 4"
    }
    if {$ck in {listbox text canvas col group split separator}} {
        return "pack $cp -side $side -fill y -padx 4 -pady 4"
    }
    return "pack $cp -side $side -padx 4 -pady 4"
}

# The command and the options that the emitter writes for a node of
# kind with text t in a parent of kind pk. The parser uses the same
# defaults: an option of the code with another value is a widget option
# of the node (-o).
proc t2t::emitDefaults {kind t pk {orient h}} {
    set inForm [expr {$pk eq "form"}]
    set ph [expr {$t ne "" && !$inForm ? [list -placeholder $t] : {}}]
    switch -- $kind {
        col - row - form - buttons {return {ttk::frame {}}}
        toolbar {return {ttk::frame {-padding 4}}}
        tab {return {ttk::frame {-padding 8}}}
        group {return [list ttk::labelframe [list -text $t -padding 8]]}
        tabs {return {ttk::notebook {}}}
        split {return [list ttk::panedwindow [list -orient [expr {$orient eq "v" ? "vertical" : "horizontal"}]]]}
        button {return [list ttk::button [list -text $t]]}
        label {return [list ttk::label [list -text $t]]}
        entry {return [list ttk::entry $ph]}
        password {return [list ttk::entry [concat {-show *} $ph]]}
        combobox {return [list ttk::combobox $ph]}
        spinbox {return [list ttk::spinbox [concat {-from 0 -to 100} $ph]]}
        checkbutton {return [list ttk::checkbutton [list -text $t -variable ::v?]]}
        radiobutton {return [list ttk::radiobutton [list -text $t -variable ::radio -value $t]]}
        scale {return {ttk::scale {-from 0 -to 100}}}
        progressbar {return {ttk::progressbar {-value 40}}}
        listbox {return {listbox {-height 6}}}
        text {return {text {-width 40 -height 8}}}
        canvas {return {canvas {-width 120 -height 120 -background #d1d5db}}}
        separator {
            return [list ttk::separator [list -orient [expr {$pk in {row toolbar buttons} ? "vertical" : "horizontal"}]]]
        }
        menu - menubar {return {menu {-tearoff 0}}}
    }
    error "no code for $kind"
}

# The stub of a command or an image that an option names: a proc that
# returns 1, or an empty photo image, so the code runs.
proc t2t::stubs {o} {
    variable stubs
    dict for {k v} $o {
        if {$k in {-command -postcommand -invalidcommand -validatecommand -xscrollcommand
                -yscrollcommand -tearoffcommand}} {
            dict set stubs "proc $v args {return 1}" 1
        } elseif {$k eq "-image"} {
            dict set stubs "image create photo $v -width 24 -height 24" 1
        }
    }
}

# The commands of one node at path cp, in a parent of kind pk.
proc t2t::emitNode {c cp pk} {
    variable vars
    variable radioOn
    lassign [parts $c] kind opts kids
    set t [t2t::dget $opts -t ""]
    set o [t2t::dget $opts -o {}]
    lassign [emitDefaults $kind $t $pk [t2t::dget $opts -orient h]] cmd defs
    stubs $o
    set lines {}
    if {$kind eq "checkbutton"} {
        if {![dict exists $o -variable]} {dict set defs -variable ::v[incr vars]}
        set v [t2t::dget $o -variable [dict get $defs -variable]]
        lappend lines "set $v [t2t::dget $o -offvalue 0]"
    }
    if {$kind eq "radiobutton" && ![info exists radioOn] && ![dict exists $o -variable]} {
        # The first radio button of the window is on.
        set radioOn 1
        lappend lines "set ::radio [list [t2t::dget $o -value $t]]"
    }
    set all [dict merge $defs $o]
    set line "$cmd $cp"
    dict for {k v} $all {append line " $k [list $v]"}
    lappend lines $line
    if {[isContainer $kind]} {
        lappend lines {*}[emitChildren $kind $cp $kids [t2t::dget $opts -align left]]
    }
    return $lines
}

proc t2t::menuLine {node mp} {
    set o [t2t::dget [lindex [parts $node] 1] -o {}]
    stubs $o
    set line "menu $mp"
    dict for {k v} [dict merge {-tearoff 0} $o] {append line " $k [list $v]"}
    return $line
}
proc t2t::emitMenubar {mb} {
    set lines [list [menuLine $mb .menubar] ". configure -menu .menubar"]
    set i 0
    foreach m [lindex [parts $mb] 2] {
        set mp .menubar.m[incr i]
        lappend lines [menuLine $m $mp]
        lappend lines ".menubar add cascade -label [list [opt $m -t]] -menu $mp"
        foreach it [lindex [parts $m] 2] {
            if {[lindex $it 0] eq "separator"} {
                lappend lines "$mp add separator"
            } else {
                lappend lines "$mp add command -label [list [opt $it -t]]"
            }
        }
    }
    return $lines
}

# ---------------------------------------------------------------------
# The parser

# The commands of a script, each as a list.
proc t2t::commands {code} {
    set out {}
    set cmd ""
    foreach line [split $code \n] {
        append cmd $line \n
        if {![info complete $cmd]} continue
        set c [string trim $cmd]
        set cmd ""
        if {$c eq "" || [string index $c 0] eq "#"} continue
        if {[catch {llength $c}]} {error "not a list: $c"}
        lappend out $c
    }
    if {[string trim $cmd] ne ""} {error "an open command at the end"}
    return $out
}

# The kind of a path from its last part.
proc t2t::pathKind {p} {
    variable kindOfShort
    set last [lindex [split $p .] end]
    if {![regexp {^([a-z]+)[0-9]+$} $last -> s] || ![dict exists $kindOfShort $s]} {return ""}
    dict get $kindOfShort $s
}
proc t2t::pathParent {p} {
    set i [string last . $p]
    expr {$i == 0 ? "." : [string range $p 0 [expr {$i-1}]]}
}

# The tree of a script of the emitter.
proc t2t::parse {code} {
    variable rowKinds
    # The widgets: path -> dict kind t opts. The order of each parent.
    set W [dict create . [dict create kind window t "" pack {} grid {} add {}]]
    set menus {}
    set menuOpts {}
    set menuOrder {}
    set labels {}
    foreach c [commands $code] {
        set cmd [lindex $c 0]
        switch -glob -- $cmd {
            set {
                # The start value of the variable of a check or a radio.
                if {[llength $c] != 3 || ![regexp {^(::)?[A-Za-z_][A-Za-z0-9_]*$} [lindex $c 1]]} {
                    error "not a command of the grammar: set"
                }
            }
            proc {
                # The stub of a command that an option names.
                if {[llength $c] != 4 || [lindex $c 2] ne "args"} {error "not a command of the grammar: proc"}
            }
            image {
                if {[lrange $c 1 2] ne {create photo}} {error "not a command of the grammar: image"}
            }
            wm {
                if {[lrange $c 1 2] ne {title .}} {error "not a command of the grammar: $cmd"}
                dict set W . t [lindex $c 3]
            }
            ttk::* - listbox - text - canvas {
                set p [lindex $c 1]
                set o [lrange $c 2 end]
                if {[llength $o] % 2} {error "odd options: $c"}
                set kind [pathKind $p]
                if {$cmd eq "ttk::label" && [regexp {\.l[0-9]+$} $p] && [pathKind [pathParent $p]] eq "form"} {
                    dict set labels $p [t2t::dget $o -text ""]
                    continue
                }
                if {$kind eq ""} {error "a path of no kind: $p"}
                set pp [pathParent $p]
                if {![dict exists $W $pp]} {error "no parent of $p"}
                set t ""
                foreach k {-text -placeholder} {if {[dict exists $o $k]} {set t [dict get $o $k]}}
                set rec [dict create kind $kind t $t pack {} grid {} add {} opts $o]
                dict set W $p $rec
            }
            menu {
                set p [lindex $c 1]
                dict set menus $p {}
                set mo [lrange $c 2 end]
                if {[dict exists $mo -tearoff] && [dict get $mo -tearoff] eq "0"} {dict unset mo -tearoff}
                dict set menuOpts $p $mo
            }
            pack {
                set p [lindex $c 1]
                set o [lrange $c 2 end]
                if {![dict exists $W $p]} {error "pack of no widget: $p"}
                set pp [pathParent $p]
                dict with W $pp {lappend pack [list $p $o]}
            }
            grid {
                if {[lindex $c 1] eq "columnconfigure"} continue
                set lp [lindex $c 1]; set wp [lindex $c 2]
                if {![dict exists $W $wp]} {error "grid of no widget: $wp"}
                set pp [pathParent $wp]
                dict with W $pp {lappend grid [list $lp $wp]}
            }
            . {
                if {[lrange $c 1 2] ne {configure -menu}} {error "not a command of the grammar: $c"}
            }
            default {
                # A method of a widget: add.
                if {[lindex $c 1] ne "add"} {error "not a command of the grammar: $cmd"}
                if {[dict exists $menus $cmd]} {
                    set what [lindex $c 2]
                    set o [lrange $c 3 end]
                    switch -- $what {
                        cascade {
                            lappend menuOrder [list [dict get $o -menu] [dict get $o -label]]
                        }
                        command {dict lappend menus $cmd [list item -t [dict get $o -label]]}
                        separator {dict lappend menus $cmd [list separator]}
                        default {error "a menu entry of no kind: $what"}
                    }
                    continue
                }
                if {![dict exists $W $cmd]} {error "add to no widget: $cmd"}
                set cp [lindex $c 2]
                set o [lrange $c 3 end]
                if {![dict exists $W $cp]} {error "add of no widget: $cp"}
                dict with W $cmd {lappend add $cp}
                if {[dict exists $o -text]} {dict set W $cp t [dict get $o -text]}
            }
        }
    }
    set tree [parseNode $W . $labels]
    if {[llength $menuOrder]} {
        set ms {}
        foreach pair $menuOrder {
            lassign $pair mp label
            lappend ms [make menu [dict create -t $label -o [t2t::dget $menuOpts $mp {}]] [t2t::dget $menus $mp {}]]
        }
        lassign [parts $tree] k o kids
        set tree [make $k $o [concat [list [make menubar [dict create -o [t2t::dget $menuOpts .menubar {}]] $ms]] $kids]]
    }
    canon $tree
}

proc t2t::parseNode {W p labels} {
    variable rowKinds
    set rec [dict get $W $p]
    set kind [dict get $rec kind]
    set opts [dict create -t [dict get $rec t]]
    if {$kind ne "window"} {
        set pk [expr {$p eq "." ? "" : [dict get [dict get $W [pathParent $p]] kind]}]
        set lo [dict get $rec opts]
        set orient [expr {[t2t::dget $lo -orient ""] eq "vertical" ? "v" : "h"}]
        set t [dict get $rec t]
        if {$pk eq "form"} {set t [t2t::dget $labels [pathParent $p].l[regsub {^.*[a-z]} $p {}] ""]}
        lassign [emitDefaults $kind $t $pk $orient] cmd defs
        set user {}
        dict for {k v} $lo {
            if {$k eq "-text" && $kind ne "group"} continue
            if {$k eq "-placeholder" && $pk ne "form"} continue
            if {[dict exists $defs $k] && [dict get $defs $k] eq $v} continue
            if {$kind eq "checkbutton" && $k eq "-variable" && [regexp {^::v[0-9]+$} $v]} continue
            if {$kind eq "group" && $k eq "-text"} continue
            if {$kind eq "split" && $k eq "-orient"} continue
            dict set user $k $v
        }
        if {[llength $user]} {dict set opts -o $user}
    }
    set kids {}
    switch -- $kind {
        form {
            foreach g [dict get $rec grid] {
                lassign $g lp wp
                set c [parseNode $W $wp $labels]
                lassign [parts $c] ck co cc
                dict set co -t [t2t::dget $labels $lp ""]
                lappend kids [make $ck $co $cc]
            }
        }
        tabs - split {
            foreach cp [dict get $rec add] {lappend kids [parseNode $W $cp $labels]}
            if {$kind eq "split" && [t2t::dget [dict get $rec opts] -orient horizontal] eq "vertical"} {
                dict set opts -orient v
            }
        }
        default {
            set dir [expr {$kind in $rowKinds ? "row" : "col"}]
            set starts {}; set ends {}
            set right 0
            foreach pk [dict get $rec pack] {
                lassign $pk cp o
                set side [t2t::dget $o -side top]
                set c [parseNode $W $cp $labels]
                if {$side in {bottom right}} {
                    lappend ends [setPlace $c end]
                    if {$side eq "right"} {set right 1}
                } elseif {[t2t::dget $o -expand 0]} {
                    lappend starts [setPlace $c fill]
                } else {
                    lappend starts $c
                }
            }
            if {$kind eq "buttons" && $right && ![llength $starts]} {
                dict set opts -align right
                set kids [lmap c [lreverse $ends] {setPlace $c start}]
            } else {
                set kids [concat $starts [lreverse $ends]]
            }
            if {$kind eq "buttons" && ![dict exists $opts -align]} {
                set pp [pathParent $p]
                foreach pk [dict get [dict get $W $pp] pack] {
                    lassign $pk cp o
                    if {$cp eq $p && [t2t::dget $o -anchor ""] eq "center"} {dict set opts -align center}
                }
            }
        }
    }
    make $kind $opts $kids
}
