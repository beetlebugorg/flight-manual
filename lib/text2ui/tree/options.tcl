# SPDX-License-Identifier: MIT
#
# The widget options of text to UI for complex windows: the table of the
# options of each ztk command, the words of an option in a request, and
# the read of those words back to an option and its value.
#
# t2t::optionTable is the one interface to the table. It gives a dict:
# ztk command -> option -> {type T values V phrases P}. When the shared
# table lib/text2ui/options.tcl is loaded (the variable t2u::options),
# t2t::optionTable gives that table. Until then it gives the table of
# this file: the options of `configure` of each command in ztk --headless,
# with a type and the values that the generator draws.
#
# The types: enum (one of the values), int and num (a number from the
# first value to the second), bool, color, font, cursor, text (words of
# a pool), list (a list of words), cmd (the name of a proc), var (the
# name of a variable), image (the name of a photo image), style, class,
# and const (one of the values, as they are).
#
# An option phrase of a request is the words of one option: "disabled",
# "width 20", "-relief sunken", "values Red, Green and Blue". The phrases
# of the table (with %v for the value) come first, then the generic form:
# the name of the option, with or without its dash, an optional "set to",
# "of", "=", or ":", and the value.

namespace eval t2t::opt {
    # The options of `configure` of each ztk command (ztk --headless).
    variable configure {
        ttk::button {-command -default -takefocus -text -textvariable -underline -width -image -compound -padding -state -cursor -style -class}
        ttk::label {-background -foreground -font -borderwidth -relief -anchor -justify -wraplength -takefocus -text -textvariable -underline -width -image -compound -padding -state -cursor -style -class}
        ttk::entry {-exportselection -font -invalidcommand -justify -show -state -textvariable -validate -validatecommand -width -xscrollcommand -foreground -background -takefocus -cursor -style -class -placeholder -placeholderforeground}
        ttk::checkbutton {-variable -onvalue -offvalue -command -takefocus -text -textvariable -underline -width -image -compound -padding -state -cursor -style -class}
        ttk::radiobutton {-variable -value -command -takefocus -text -textvariable -underline -width -image -compound -padding -state -cursor -style -class}
        ttk::scale {-command -variable -orient -from -to -value -length -state -takefocus -cursor -style -class}
        ttk::combobox {-height -postcommand -values -exportselection -font -invalidcommand -justify -show -state -textvariable -validate -validatecommand -width -xscrollcommand -foreground -background -takefocus -cursor -style -class -placeholder -placeholderforeground}
        ttk::spinbox {-values -from -to -increment -format -command -wrap -exportselection -font -invalidcommand -justify -show -state -textvariable -validate -validatecommand -width -xscrollcommand -foreground -background -takefocus -cursor -style -class -placeholder -placeholderforeground}
        ttk::progressbar {-orient -length -mode -maximum -variable -value -phase -takefocus -cursor -style -class}
        listbox {-activestyle -background -borderwidth -cursor -disabledforeground -exportselection -font -foreground -height -highlightbackground -highlightcolor -highlightthickness -justify -relief -selectbackground -selectborderwidth -selectforeground -selectmode -setgrid -state -takefocus -width -xscrollcommand -yscrollcommand -listvariable -emptytext}
        text {-autoseparators -background -blockcursor -borderwidth -cursor -endline -exportselection -font -foreground -height -highlightbackground -highlightcolor -highlightthickness -inactiveselectbackground -insertbackground -insertborderwidth -insertofftime -insertontime -insertunfocussed -insertwidth -maxundo -padx -pady -relief -selectbackground -selectborderwidth -selectforeground -setgrid -spacing1 -spacing2 -spacing3 -startline -state -tabs -tabstyle -takefocus -undo -width -wrap -xscrollcommand -yscrollcommand}
        canvas {-background -borderwidth -closeenough -confine -cursor -height -highlightbackground -highlightcolor -highlightthickness -insertbackground -insertborderwidth -insertofftime -insertontime -insertwidth -offset -relief -scrollregion -selectbackground -selectborderwidth -selectforeground -state -takefocus -width -xscrollcommand -xscrollincrement -yscrollcommand -yscrollincrement}
        ttk::separator {-orient -takefocus -cursor -style -class}
        ttk::frame {-borderwidth -padding -relief -width -height -takefocus -cursor -style -class}
        ttk::labelframe {-labelanchor -text -underline -labelwidget -borderwidth -padding -relief -width -height -takefocus -cursor -style -class}
        ttk::notebook {-width -height -padding -takefocus -cursor -style -class}
        ttk::panedwindow {-orient -width -height -takefocus -cursor -style -class}
        menu {-activebackground -activeborderwidth -activeforeground -background -bd -bg -borderwidth -cursor -disabledforeground -fg -font -foreground -postcommand -relief -selectcolor -takefocus -tearoff -tearoffcommand -title -type}
    }
    # The options that a key of the tree gives, and the options that the
    # grammar cannot give, with the reason.
    variable byKey {
        -text {the text of the node (-t)} -placeholder {the text of a field out of a form (-t)}
        ttk::panedwindow:-orient {the key -orient of a split}
        menu:-type {the emitter: a menu bar or a menu}
    }
    variable excluded {
        ttk::labelframe:-labelwidget {needs a second widget as the title}
    }
    # The spec of each option name. A spec of a command (cmd:-option)
    # comes first.
    variable specs {
        -command {type cmd} -postcommand {type cmd} -invalidcommand {type cmd}
        -validatecommand {type cmd} -xscrollcommand {type cmd} -yscrollcommand {type cmd}
        -tearoffcommand {type cmd}
        -variable {type var} -textvariable {type var} -listvariable {type var}
        -default {type enum values {normal active disabled} phrases {active {{the default button} {default button}}}}
        -takefocus {type bool phrases {0 {{no focus} {not focusable}} 1 {{takes focus} focusable}}}
        -underline {type int values {0 3} phrases {{underline %v} {letter %v underlined}}}
        -width {type int values {5 60} phrases {{width %v} {%v wide} {%v characters wide}}}
        -height {type int values {3 20} phrases {{height %v} {%v tall} {%v lines tall} {%v rows}}}
        -image {type image}
        -compound {type enum values {none text image center top bottom left right} phrases {left {{icon on the left}} top {{icon above the text}}}}
        -padding {type int values {2 20} phrases {{padding %v} {%v pixels of padding}}}
        -state {type enum values {normal disabled} phrases {disabled {disabled {greyed out} inactive} normal {enabled}}}
        -cursor {type cursor}
        -style {type style}
        -class {type class}
        -background {type color phrases {{%v background} {background %v}}}
        -bg {type color} -fg {type color}
        -foreground {type color phrases {{%v text} {text color %v} {foreground %v}}}
        -font {type font phrases {{font %v} {in %v}}}
        -borderwidth {type int values {1 6} phrases {{border %v} {a border of %v}}}
        -bd {type int values {1 6}}
        -relief {type enum values {flat groove raised ridge solid sunken} phrases {sunken {sunken} raised {raised} groove {grooved} ridge {ridged} solid {solid} flat {flat}}}
        -anchor {type enum values {n ne e se s sw w nw center} phrases {w {{anchored west} {anchored left}} e {{anchored east} {anchored right}} center {{anchored center}}}}
        -justify {type enum values {left center right} phrases {right {{right justified} {justified right}} center {{centered text} {justified center}} left {{left justified}}}}
        -wraplength {type int values {80 400} phrases {{wrapping at %v} {wraplength %v}}}
        -exportselection {type bool}
        -show {type const values {* • #} phrases {{showing %v} {masked with %v}}}
        -validate {type enum values {none focus focusin focusout key all} phrases {key {{validated on each key}} focusout {{validated on focus out}}}}
        -placeholderforeground {type color}
        -onvalue {type const values {yes on 1 enabled}} -offvalue {type const values {no off 0 disabled}}
        -value {type int values {1 99} phrases {{at %v} {value %v} {set to %v}}}
        -orient {type enum values {horizontal vertical} phrases {vertical {vertical} horizontal {horizontal}}}
        -from {type int values {1 50} phrases {{from %v} {starting at %v}}}
        -to {type int values {60 1000} phrases {{to %v} {up to %v}}}
        -length {type int values {100 400} phrases {{length %v} {%v pixels long}}}
        -values {type list phrases {{values %v} {with the values %v} {options %v} {choices %v}}}
        -increment {type const values {2 5 10 0.5 0.1} phrases {{step %v} {in steps of %v}}}
        -format {type const values {%.1f %.2f %3.0f %5.2f}}
        -wrap {type bool phrases {1 {{that wraps around}}}}
        -mode {type enum values {determinate indeterminate} phrases {indeterminate {indeterminate {busy style}}}}
        -maximum {type int values {10 500} phrases {{maximum %v} {max %v}}}
        -phase {type int values {1 20}}
        -activestyle {type enum values {dotbox none underline}}
        -disabledforeground {type color}
        -highlightbackground {type color} -highlightcolor {type color}
        -highlightthickness {type int values {0 4}}
        -selectbackground {type color phrases {{%v selection}}} -selectforeground {type color}
        -selectborderwidth {type int values {0 3}}
        -selectmode {type enum values {single browse multiple extended} phrases {multiple {{multiple selection}} extended {{extended selection}} single {{single selection}}}}
        -setgrid {type bool}
        -emptytext {type text pool empty phrases {{empty text %v} {saying %v when empty}}}
        -autoseparators {type bool} -blockcursor {type bool phrases {1 {{block cursor}}}}
        -endline {type int values {5 50}} -startline {type int values {1 4}}
        -inactiveselectbackground {type color}
        -insertbackground {type color} -insertborderwidth {type int values {0 3}}
        -insertofftime {type int values {100 600}} -insertontime {type int values {100 900}}
        -insertunfocussed {type enum values {none hollow solid}}
        -insertwidth {type int values {1 4}}
        -maxundo {type int values {10 200}}
        -padx {type int values {2 20}} -pady {type int values {2 20}}
        -spacing1 {type int values {1 10}} -spacing2 {type int values {1 10}} -spacing3 {type int values {1 10}}
        -tabs {type const values {{1c 2c} {2c 4c 6c} {40 80}}}
        -tabstyle {type enum values {tabular wordprocessor}}
        -undo {type bool phrases {1 {{with undo} {undo enabled}}}}
        -closeenough {type const values {1.0 2.0 3.0}}
        -confine {type bool}
        -offset {type const values {0,0 10,10 n s}}
        -scrollregion {type const values {{0 0 400 300} {0 0 1000 800}}}
        -xscrollincrement {type int values {5 30}} -yscrollincrement {type int values {5 30}}
        -labelanchor {type enum values {nw n ne en e es se s sw ws w wn} phrases {n {{title centered}}}}
        -activebackground {type color} -activeborderwidth {type int values {0 3}}
        -activeforeground {type color} -selectcolor {type color}
        -tearoff {type bool phrases {1 {{that tears off} tearoff}}}
        -title {type text pool title}
        ttk::entry:-state {type enum values {normal disabled readonly} phrases {disabled {disabled {greyed out}} readonly {{read only} readonly}}}
        ttk::combobox:-state {type enum values {normal disabled readonly} phrases {disabled {disabled {greyed out}} readonly {{read only} readonly}}}
        ttk::spinbox:-state {type enum values {normal disabled readonly} phrases {disabled {disabled} readonly {{read only}}}}
        ttk::separator:-orient {type enum values {horizontal vertical}}
        text:-wrap {type enum values {none char word} phrases {word {{word wrap} {wrapping words}} none {{no wrap}}}}
        ttk::progressbar:-value {type int values {1 99} phrases {{at %v} {value %v} {%v percent}}}
    }
    variable pools {
        cmd {save refresh openFile onChange validateName apply search reload onSelect quit start stop
            update showHelp check scrolled post clear}
        var {name email volume enabled choice items level agree mode count status query path}
        image {icon logo avatar photo}
        color {red blue green white black gray orange #2563eb #f3f4f6 #111827 navy yellow}
        font {TkFixedFont TkHeadingFont TkSmallCaptionFont {Helvetica 12} {Courier 10} {Helvetica 14 bold}}
        cursor {hand2 watch xterm arrow crosshair fleur}
        empty {{No items} {Nothing here} Empty {No results}}
        title {Tools Options Recent Actions}
        list {Red Green Blue Small Medium Large Low High Daily Weekly Monthly English French German}
    }
    variable styles {
        ttk::button {Accent.TButton Toolbutton} ttk::checkbutton {Switch.TCheckbutton Toolbutton}
        ttk::radiobutton {Toolbutton} ttk::label {Heading.TLabel} ttk::entry {TEntry}
        ttk::combobox {TCombobox} ttk::spinbox {TSpinbox} ttk::scale {Horizontal.TScale}
        ttk::progressbar {Horizontal.TProgressbar} ttk::separator {TSeparator} ttk::frame {Card.TFrame TFrame}
        ttk::labelframe {TLabelframe} ttk::notebook {TNotebook} ttk::panedwindow {TPanedwindow}
    }
    # The ztk command of each kind of the grammar.
    variable cmdOf {
        button ttk::button label ttk::label entry ttk::entry password ttk::entry
        checkbutton ttk::checkbutton radiobutton ttk::radiobutton scale ttk::scale
        combobox ttk::combobox spinbox ttk::spinbox progressbar ttk::progressbar
        listbox listbox text text canvas canvas separator ttk::separator
        col ttk::frame row ttk::frame form ttk::frame buttons ttk::frame toolbar ttk::frame
        tab ttk::frame group ttk::labelframe tabs ttk::notebook split ttk::panedwindow
        menubar menu menu menu
    }
    variable table {}
}

# The table: ztk command -> option -> spec. The spec of each option comes
# from specs above. When the shared table of text to UI is loaded
# (lib/text2ui/options.tcl, t2u::options), its words of an option go in
# too: its phrases before the value and after the value, its adjectives
# of the values of an enum, and its words of on and off. An option that
# the shared table has with no words, and a command that it does not
# have (canvas, ttk::notebook, ttk::panedwindow, menu), keep only the
# words of specs.
proc t2t::optionTable {} {
    variable ::t2t::opt::table
    if {$table ne ""} {return $table}
    set out {}
    dict for {cmd opts} $::t2t::opt::configure {
        foreach o $opts {
            if {[dict exists $::t2t::opt::byKey $o] || [dict exists $::t2t::opt::byKey $cmd:$o]
                || [dict exists $::t2t::opt::excluded $cmd:$o]} continue
            if {[dict exists $::t2t::opt::specs $cmd:$o]} {
                set spec [dict get $::t2t::opt::specs $cmd:$o]
            } elseif {[dict exists $::t2t::opt::specs $o]} {
                set spec [dict get $::t2t::opt::specs $o]
            } else {
                error "no spec for $cmd $o"
            }
            if {[info exists ::t2u::options]} {set spec [t2t::opt::shared $cmd $o $spec]}
            dict set out $cmd $o $spec
        }
    }
    set table $out
}

# The spec of an option with the words of the shared table added.
proc t2t::opt::shared {cmd o spec} {
    set name [string range $o 1 end]
    if {![dict exists $::t2u::options $cmd $name]} {return $spec}
    set sh [dict get $::t2u::options $cmd $name]
    if {[dict get $sh type] eq ""} {return $spec}
    set type [dict get $spec type]
    set phrases [t2t::dget $spec phrases {}]
    switch -- $type {
        enum {
            set vals [t2t::dget $spec values {}]
            foreach {w v} [t2t::dget $sh adj {}] {
                if {$v ni $vals} continue
                set ps [t2t::dget $phrases $v {}]
                if {$w ni $ps} {lappend ps $w}
                dict set phrases $v $ps
            }
        }
        bool {
            foreach {v key} {1 phrases 0 off} {
                set ps [t2t::dget $phrases $v {}]
                foreach w [t2t::dget $sh $key {}] {if {$w ni $ps} {lappend ps $w}}
                if {[llength $ps]} {dict set phrases $v $ps}
            }
        }
        const - list - style - class {}
        default {
            foreach w [t2t::dget $sh phrases {}] {
                if {"$w %v" ni $phrases} {lappend phrases "$w %v"}
            }
            foreach w [t2t::dget $sh post {}] {
                if {"%v $w" ni $phrases} {lappend phrases "%v $w"}
            }
        }
    }
    if {[llength $phrases]} {dict set spec phrases $phrases}
    return $spec
}

proc t2t::opt::cmdOf {kind} {
    variable cmdOf
    if {[dict exists $cmdOf $kind]} {return [dict get $cmdOf $kind]}
    return ""
}

# The options that a kind can have.
proc t2t::opt::optionsOf {kind} {
    set cmd [cmdOf $kind]
    if {$cmd eq ""} {return {}}
    set t [t2t::optionTable]
    if {![dict exists $t $cmd]} {return {}}
    set opts [dict keys [dict get $t $cmd]]
    # The emitter writes these from the tree.
    if {$kind eq "password"} {set opts [lsearch -all -inline -not -exact $opts -show]}
    return $opts
}
proc t2t::opt::spec {kind o} {dict get [t2t::optionTable] [cmdOf $kind] $o}

# ---------------------------------------------------------------------
# The generator: a random value of an option, and its words.

proc t2t::opt::drawValue {kind o} {
    variable pools; variable styles
    set spec [spec $kind $o]
    set type [dict get $spec type]
    set vals [t2t::dget $spec values {}]
    switch -- $type {
        enum - const {return [t2t::gen::pick $vals]}
        int {return [t2t::gen::between {*}$vals]}
        num {return [format %.1f [expr {[lindex $vals 0] + [t2t::gen::rnd 100] / 100.0 * ([lindex $vals 1] - [lindex $vals 0])}]]}
        bool {return [t2t::gen::rnd 2]}
        color - font - cursor - cmd - var - image {return [t2t::gen::pick [dict get $pools $type]]}
        text {return [t2t::gen::pick [dict get $pools [dict get $spec pool]]]}
        list {
            set n [t2t::gen::between 2 4]
            set out {}
            foreach v [t2t::gen::shuffle [dict get $pools list]] {
                lappend out $v
                if {[llength $out] == $n} break
            }
            return $out
        }
        style {return [t2t::gen::pick [dict get $styles [cmdOf $kind]]]}
        class {return "My[string totitle [regsub {^ttk::} [cmdOf $kind] {}]]"}
    }
    error "no draw for $type"
}

# The words of an option and its value: a list of tokens.
proc t2t::opt::words {kind o v} {
    set spec [spec $kind $o]
    set type [dict get $spec type]
    set phrases [t2t::dget $spec phrases {}]
    set name [string range $o 1 end]
    set vw [valueWords $type $v]
    # The phrases of a value of an enum or a bool.
    if {$type in {enum bool} && [dict exists $phrases $v] && [t2t::gen::chance 0.6]} {
        return [t2t::tokens [t2t::gen::pick [dict get $phrases $v]]]
    }
    if {$type ni {enum bool} && [llength $phrases] && [t2t::gen::chance 0.55]} {
        set p [t2t::gen::pick $phrases]
        set out {}
        foreach w [split $p " "] {
            if {$w eq "%v"} {lappend out {*}$vw} else {lappend out {*}[t2t::tokens $w]}
        }
        return $out
    }
    set form [t2t::gen::wpick {dash 3 name 4 setto 2}]
    switch -- $form {
        dash {return [concat [list $o] $vw]}
        name {return [concat [list $name] $vw]}
        setto {return [concat [list $name set to] $vw]}
    }
}

proc t2t::opt::valueWords {type v} {
    switch -- $type {
        bool {return [list [expr {$v ? "on" : "off"}]]}
        list {
            set out {}
            set n [llength $v]
            set i 0
            foreach x $v {
                incr i
                if {$i > 1} {lappend out [expr {$i == $n ? "and" : ","}]}
                lappend out {*}[t2t::tokens $x]
            }
            return $out
        }
        default {return [t2t::tokens $v]}
    }
}

# ---------------------------------------------------------------------
# The read of the words of one option.

# Gives {option value}, or an error.
proc t2t::opt::read {kind toks} {
    set opts [optionsOf $kind]
    if {![llength $opts]} {error "no options for $kind"}
    set low [lmap w $toks {string tolower $w}]
    set text [join $low " "]
    # The phrases of the table.
    foreach o $opts {
        set spec [spec $kind $o]
        set type [dict get $spec type]
        set phrases [t2t::dget $spec phrases {}]
        if {$type in {enum bool}} {
            dict for {v ps} $phrases {
                foreach p $ps {
                    if {[join [t2t::tokens $p] " "] eq $text} {return [list $o $v]}
                }
            }
            continue
        }
        foreach p $phrases {
            set r [matchPhrase [split $p " "] $toks]
            if {$r ne ""} {
                set v [parseValue $kind $o $r]
                set len [expr {[llength $toks] - [llength $r]}]
                if {$v ne "\0" && (![info exists best] || $len > [lindex $best 0])} {
                    set best [list $len $o $v]
                }
            }
        }
    }
    # The phrase with the most words wins: "using the font X" is the font
    # X, not the value "the font X" of the phrase "using".
    if {[info exists best]} {return [lrange $best 1 2]}
    # The generic form: the name, a connective, the value.
    set first [lindex $low 0]
    set name [string trimleft $first -]
    set found ""
    foreach o $opts {
        if {$name eq [string range $o 1 end]} {set found $o; break}
    }
    if {$found eq "" && [string length $name] >= 5} {
        foreach o $opts {
            if {[t2t::near $name [string range $o 1 end]]} {set found $o; break}
        }
    }
    if {$found eq ""} {error "no option for \"[join $toks " "]\""}
    set rest [lrange $toks 1 end]
    if {[string tolower [lrange $rest 0 1]] eq "set to"} {set rest [lrange $rest 2 end]}
    if {[string tolower [lindex $rest 0]] in {of = : to is}} {set rest [lrange $rest 1 end]}
    set v [parseValue $kind $found $rest]
    if {$v eq "\0"} {error "no value of $found in \"[join $toks " "]\""}
    list $found $v
}

# The value tokens of a phrase with %v, or "".
proc t2t::opt::matchPhrase {pt toks} {
    set pre {}; set post {}
    set at [lsearch -exact $pt %v]
    if {$at < 0} {return ""}
    set pre [lmap w [lrange $pt 0 [expr {$at - 1}]] {string tolower $w}]
    set post [lmap w [lrange $pt [expr {$at + 1}] end] {string tolower $w}]
    set low [lmap w $toks {string tolower $w}]
    set np [llength $pre]; set nq [llength $post]
    if {[llength $low] <= $np + $nq} {return ""}
    if {[lrange $low 0 [expr {$np - 1}]] ne $pre} {return ""}
    if {$nq && [lrange $low end-[expr {$nq - 1}] end] ne $post} {return ""}
    lrange $toks $np end-$nq
}

# The value of an option from its tokens, or \0 when they do not fit.
proc t2t::opt::parseValue {kind o toks} {
    variable pools
    if {![llength $toks]} {return \0}
    # A connective is not a value: "font set to X" is the generic form.
    if {[string tolower [lindex $toks 0]] in {set to of = : is}} {return \0}
    set spec [spec $kind $o]
    set type [dict get $spec type]
    set text [t2t::joinWords $toks]
    switch -- $type {
        int {
            if {[llength $toks] != 1 || ![string is integer -strict $text]} {return \0}
            return [expr {$text + 0}]
        }
        num {
            if {[llength $toks] != 1 || ![string is double -strict $text]} {return \0}
            return $text
        }
        bool {
            set w [string tolower $text]
            if {$w in {1 on yes true}} {return 1}
            if {$w in {0 off no false}} {return 0}
            return \0
        }
        enum {
            set w [string tolower $text]
            if {$w in [dict get $spec values]} {return $w}
            return \0
        }
        const {
            set w [join $toks " "]
            foreach v [dict get $spec values] {if {$v eq $w || $v eq $text} {return $v}}
            return \0
        }
        list {
            set items {}
            set cur {}
            foreach w $toks {
                if {$w in {, and / or}} {
                    if {[llength $cur]} {lappend items [join $cur " "]; set cur {}}
                } else {
                    lappend cur $w
                }
            }
            if {[llength $cur]} {lappend items [join $cur " "]}
            if {![llength $items]} {return \0}
            return $items
        }
        color {
            if {[llength $toks] != 1} {return \0}
            set w [string tolower $text]
            if {[regexp {^#[0-9a-f]{6}$} $w] || $w in [dict get $pools color]} {return $w}
            return \0
        }
        font {
            if {[llength $toks] == 1} {return $text}
            return [join $toks " "]
        }
        cmd - var - image - cursor - style - class {
            if {[llength $toks] != 1 || ![regexp {^[A-Za-z][A-Za-z0-9_.]*$} $text]} {return \0}
            return $text
        }
        text {return $text}
    }
    return \0
}
