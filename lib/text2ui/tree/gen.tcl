# SPDX-License-Identifier: MIT
#
# The generator of text to UI for complex windows
# (docs/dev/text-to-ui-complex.md): an endless stream of windows, each
# with requests in words and the gold label of each token.
#
# t2t::gen::sample SEED INDEX ?NREQ? gives a dict: the gold tree, its
# shape, and NREQ requests. A request is a dict: text, toks, tags,
# parents (see lib/text2ui/tree/read.tcl), and gold (the tree of the
# words of that request: a short request leaves out parts). The same
# SEED and INDEX give the same sample on each host: the random numbers
# come from a generator of 32 bits that the sample seeds from SEED and
# INDEX, with no global state.
#
# A sample starts from a pattern of real apps, with a weight. The
# pattern gives a tree of mention nodes (G): a kind, texts, a count, a
# place, and children. The realizer writes each node as a phrase, with
# the tag of each token, and a symbol for the parent of each token that
# needs one; the symbols become indexes at the end.
#
# Held out: the shape of a tree with a hash of 0 mod 10 is a test shape.
# t2t::gen::train skips each sample with a test shape, and dev and test
# take only such samples. The texts of the pools are split too: a text
# with a hash of 0 mod 5 goes only in the dev and test sets.

namespace eval t2t::gen {
    variable state 1
    variable mode train
}

# ---------------------------------------------------------------------
# Random numbers

proc t2t::gen::seed {seed index} {
    variable state
    set s [expr {($seed * 2654435761 + $index * 40503 + 12345) & 0xffffffff}]
    # A few rounds of mixing.
    for {set i 0} {$i < 3} {incr i} {
        set s [expr {(($s ^ ($s >> 16)) * 0x45d9f3b) & 0xffffffff}]
    }
    set state [expr {$s ^ ($s >> 16)}]
}
proc t2t::gen::rnd {n} {
    variable state
    set state [expr {($state * 1664525 + 1013904223) & 0xffffffff}]
    expr {(($state >> 8) * $n) >> 24}
}
proc t2t::gen::chance {p} {
    expr {[rnd 1000000] < $p * 1000000}
}
proc t2t::gen::pick {list} {lindex $list [rnd [llength $list]]}
# A pick by weight from {item weight item weight ...}.
proc t2t::gen::wpick {pairs} {
    set total 0
    foreach {x w} $pairs {incr total $w}
    set r [rnd $total]
    foreach {x w} $pairs {
        if {$r < $w} {return $x}
        incr r -$w
    }
}
proc t2t::gen::between {a b} {expr {$a + [rnd [expr {$b - $a + 1}]]}}
proc t2t::gen::shuffle {list} {
    set n [llength $list]
    for {set i [expr {$n - 1}]} {$i > 0} {incr i -1} {
        set j [rnd [expr {$i + 1}]]
        set t [lindex $list $i]
        lset list $i [lindex $list $j]
        lset list $j $t
    }
    return $list
}

# ---------------------------------------------------------------------
# The pools of texts

namespace eval t2t::gen {
    variable pools {
        field {Name {First name} {Last name} Email {Email address} Username Password Phone
            {Phone number} Address Street City {Zip code} {Postal code} Country State Company Website
            Age Birthday {Card number} Expiry CVV Subject Title Author Tags Host Port Path
            Timeout {Font size} Language Volume Brightness Speed Quantity Price Width Height
            Server Database {API key} Proxy Retries Interval {Max connections} {Backup folder}
            Nickname {Display name} {Time zone} Currency Units Location Query Filename Folder
            Department {Job title} Amount Discount Note Code {Promo code} Account {User ID}
            Gender Weight Duration Start End Delay Limit Rate Threshold {Coupon} Version Branch}
        combo {Theme Language Country Font Size Format Quality Region {Time zone} Currency
            Category Priority Status Type Mode Layout Sort Encoding Resolution Unit Level
            {Line ending} Voice Device Output Input Printer Account Profile Template Style}
        spin {{Font size} Quantity Port Retries Age Count Copies Columns Rows Margin Zoom
            {Tab width} Timeout Interval Year Day Minutes Seconds Volume Speed}
        scale {Volume Brightness Speed Zoom Contrast Opacity Balance Quality Size Progress
            Temperature Bass Treble Gain Sensitivity Saturation}
        button {OK Cancel Apply Save Open Close Delete Add Remove Edit New {Sign in} {Log in}
            {Sign up} Submit Send Reset Clear Next Back Previous Finish Help Search Refresh
            Export Import Print Copy Paste Undo Redo Play Pause Stop Record Connect Disconnect
            Upload Download Retry Skip Yes No Continue Browse Run Build Install Update Login
            Register {Forgot password} {Add item} {Check out} {Buy now} Share Like Reply
            {New file} {Save as} Rename Move Archive Filter Sort Go Start Test Deploy Sync}
        check {{Remember me} {Show password} {Enable notifications} {Dark mode} {Auto save}
            {Start at login} {Send usage data} {Wrap lines} {Show hidden files}
            {I agree to the terms} {Subscribe to the newsletter} {Use SSL} Mute Shuffle Repeat
            {Keep me signed in} {Check for updates} {Show line numbers} Bold Italic Underline
            {Match case} {Whole words} {Read only} {Enable sound} {Open on startup}
            {Show toolbar} Notifications {Use proxy} {Save history} {Spell check} {Auto play}}
        radio {Small Medium Large Light Dark System Daily Weekly Monthly {Credit card} PayPal
            Cash Low High Normal Left Right Center Yes No Never Always Male Female Other
            {Bank transfer} Standard Express Ascending Descending}
        label {Ready Welcome {Welcome back} Status Title Artist Album Total Saved Connected
            {Version 1.0} {No file open} {0 items} Hello Loading Done Offline Online
            {Song title} {Now playing} {Track name} Summary Details Warning Error Info
            {Are you sure?} {Delete this file?} {Unsaved changes} Score Time Level Result
            {Line 1, Column 1} {3 files} Name Description Instructions}
        tab {General Advanced Appearance Network Privacy Account Security Display Sound
            Editor Keyboard Shortcuts Updates About Notifications Storage Profile Billing
            Fonts Colors Plugins Language Sync Backup Users Permissions Overview Details
            Settings Logs History}
        menu {File Edit View Help Tools Window Format Insert Run Go Settings Image Project
            Selection Navigate Debug Terminal Bookmarks History Account}
        item {New Open Save {Save as} Close Quit Exit Undo Redo Cut Copy Paste Find Replace
            {Zoom in} {Zoom out} About Preferences Print Export {Select all} {Open recent}
            Import Delete Rename Refresh Settings {Check for updates} Documentation
            {Full screen} Reload Duplicate}
        title {Login {Sign in} {Sign up} Settings Preferences Contact Payment Profile Search
            Options Connection Account Checkout {New user} Feedback Register Order Booking
            Shipping Billing {Reset password} Survey Subscribe {Edit user} {New task}
            {New project} Export Import Upload Report Filters Properties Info Network}
        group {Display Sound Network Account Details Options Filters Output Statistics
            {Recent files} Summary Info Appearance Advanced Personal Shipping Billing
            Preview Notes Log Files Contacts Inbox Messages Results History Queue}
        tool {New Open Save Cut Copy Paste Undo Redo Print Bold Italic Find Refresh Back
            Forward Home Run Stop Debug Share Delete Add Upload Download Settings Zoom Sync}
    }
}

# A text of a pool: a train text, or in dev and test a held-out text.
proc t2t::gen::text {pool} {
    variable pools; variable mode; variable split
    if {![info exists split]} {
        set split {}
        dict for {p list} $pools {
            set tr {}; set te {}
            foreach t $list {
                if {[t2t::hash $t] % 5 == 0} {lappend te $t} else {lappend tr $t}
            }
            dict set split $p [list $tr $te]
        }
    }
    lassign [dict get $split $pool] tr te
    if {$mode eq "train" || ![llength $te] || [chance 0.4]} {return [pick $tr]}
    pick $te
}
# N different texts of a pool.
proc t2t::gen::texts {pool n} {
    set out {}
    for {set tries 0} {[llength $out] < $n && $tries < 50} {incr tries} {
        set t [text $pool]
        if {$t ni $out} {lappend out $t}
    }
    return $out
}

# ---------------------------------------------------------------------
# The patterns

# A mention node: KIND, then keys -t (a list of texts), -n (a count),
# -p (a list of place words), -k (a list of children), -opt 1 (a short
# request can leave it out).
proc t2t::gen::G {kind args} {
    dict merge [dict create kind $kind t {} n {} p {} k {} opt 0] \
        [dict map {k v} $args {set v}]
}
proc t2t::gen::node {kind args} {
    set d [dict create kind $kind t {} n {} p {} k {} opt 0 o {}]
    foreach {k v} $args {dict set d [string range $k 1 end] $v}
    return $d
}

# A field node: a kind of field with a label.
proc t2t::gen::field {} {
    set kind [wpick {entry 10 password 1 combobox 3 spinbox 2 scale 1}]
    switch -- $kind {
        entry {set t [text field]}
        password {set kind entry; set t Password}
        combobox {set t [text combo]}
        spinbox {set t [text spin]}
        scale {set t [text scale]}
    }
    node $kind -t [list $t]
}
proc t2t::gen::fields {n} {
    set out {}
    set seen {}
    for {set i 0} {[llength $out] < $n && $i < 20} {incr i} {
        set f [field]
        set t [lindex [dict get $f t] 0]
        if {$t in $seen} continue
        lappend seen $t
        lappend out $f
    }
    # Two entries one after the other can be one plural mention.
    return $out
}
# Buttons: one mention of N buttons.
proc t2t::gen::buttons {n args} {
    node button -t [texts button $n] {*}$args
}
proc t2t::gen::bottomPlace {} {
    wpick {{bottom right} 5 bottom 3 {} 2 {bottom center} 1 {bottom left} 1}
}

proc t2t::gen::pattern {} {
    wpick {form 18 settings 12 toolbar 12 master 10 dialog 10 player 6 editor 10
        dashboard 7 mix 15}
}

# The mention tree of a pattern: a window node.
proc t2t::gen::window {pattern} {
    set kids {}
    set title {}
    switch -- $pattern {
        form {
            set title [list [text title]]
            set fs [fields [between 1 5]]
            # Entries with no other key can join in one plural mention.
            if {[llength $fs] >= 2 && [chance 0.3]} {
                set ts {}
                set rest {}
                foreach f $fs {
                    if {[dict get $f kind] eq "entry"} {lappend ts {*}[dict get $f t]} else {lappend rest $f}
                }
                if {[llength $ts] >= 2} {set fs [concat [list [node entry -t $ts]] $rest]}
            }
            lappend kids {*}$fs
            if {[chance 0.5]} {lappend kids [node checkbutton -t [list [text check]] -opt 1]}
            if {[chance 0.15]} {lappend kids [node radiobutton -t [texts radio [between 2 3]] -opt 1]}
            lappend kids [buttons [between 1 3] -p [bottomPlace]]
            set inner [node form -t [expr {[chance 0.6] ? $title : {}}] -k $kids]
            if {[chance 0.5]} {return [node window -k [list $inner]]}
            return [node window -t [dict get $inner t] -k $kids]
        }
        settings {
            set title [list [wpick {Settings 5 Preferences 3 Options 2}]]
            set tabs {}
            foreach name [texts tab [between 2 4]] {
                set tk {}
                if {[chance 0.8]} {
                    foreach f [fields [between 1 3]] {lappend tk $f}
                    if {[chance 0.5]} {lappend tk [node checkbutton -t [list [text check]] -opt 1]}
                }
                lappend tabs [node tab -t [list $name] -k $tk]
            }
            lappend kids [node tabs -k $tabs]
            if {[chance 0.5]} {lappend kids [buttons [between 2 3] -p [bottomPlace] -opt 1]}
        }
        toolbar {
            set tools {}
            foreach t [texts tool [between 2 5]] {lappend tools [node button -t [list $t]]}
            if {[chance 0.5]} {lappend tools [node entry -t {Search} -p {right} -opt 1]}
            lappend kids [node toolbar -k $tools]
            switch -- [wpick {listtext 4 text 3 canvas 2 split 1}] {
                listtext {
                    lappend kids [node listbox -p {left}] [node text -p {fill}]
                }
                text {lappend kids [node text -p [expr {[chance 0.5] ? "fill" : ""}]]}
                canvas {lappend kids [node canvas -p {fill}]}
                split {lappend kids [node split -k [list [node listbox -p left] [node text]]]}
            }
            if {[chance 0.4]} {lappend kids [node label -t [list [text label]] -p {bottom} -opt 1]}
        }
        master {
            set side [wpick {left 3 right 1}]
            lappend kids [node listbox -p [list $side]]
            if {[chance 0.6]} {
                lappend kids {*}[fields [between 1 4]]
                if {[chance 0.5]} {lappend kids [buttons [between 1 2] -opt 1]}
            } else {
                lappend kids [node text -p {fill}]
            }
            if {[chance 0.3]} {lappend kids [buttons [between 2 3] -p [bottomPlace] -opt 1]}
        }
        dialog {
            set title [expr {[chance 0.5] ? [list [text title]] : {}}]
            lappend kids [node label -t [list [text label]]]
            if {[chance 0.4]} {lappend kids [node entry -t [list [text field]] -opt 1]}
            if {[chance 0.2]} {lappend kids [node checkbutton -t [list [text check]] -opt 1]}
            lappend kids [buttons [between 1 3] -p [bottomPlace]]
        }
        player {
            if {[chance 0.8]} {lappend kids [node canvas -p [list [wpick {left 4 top 1 right 1}]]]}
            lappend kids [node label -t [texts label [between 1 2]]]
            lappend kids [node [wpick {scale 3 progressbar 1}]]
            lappend kids [node button -t [pick {{Play Pause Next} {Previous Play Next}
                {Play Pause} {Previous Play Pause Next} {Play Stop} {Back Play Forward}}]]
            if {[chance 0.3]} {lappend kids [node scale -t Volume -opt 1]}
        }
        editor {
            set menus {}
            foreach m [texts menu [between 1 4]] {
                set items {}
                if {[chance 0.7]} {
                    foreach it [texts item [between 1 4]] {lappend items [node item -t [list $it]]}
                }
                lappend menus [node menu -t [list $m] -k $items]
            }
            lappend kids [node menubar -k $menus]
            if {[chance 0.4]} {
                set tools {}
                foreach t [texts tool [between 2 4]] {lappend tools [node button -t [list $t]]}
                lappend kids [node toolbar -k $tools -opt 1]
            }
            lappend kids [node text -p [expr {[chance 0.7] ? "fill" : ""}]]
            if {[chance 0.6]} {lappend kids [node label -t [list [text label]] -p {bottom} -opt 1]}
        }
        dashboard {
            foreach g [texts group [between 1 3]] {
                set gk {}
                switch -- [wpick {labels 3 progress 2 list 2 checks 1}] {
                    labels {lappend gk [node label -t [texts label [between 1 3]]]}
                    progress {
                        lappend gk [node label -t [list [text label]]]
                        lappend gk [node progressbar -n [between 1 2]]
                    }
                    list {lappend gk [node listbox]}
                    checks {lappend gk [node checkbutton -t [texts check [between 2 3]]]}
                }
                lappend kids [node group -t [list $g] -k $gk]
            }
            if {[chance 0.4]} {lappend kids [buttons 1 -p {bottom right} -opt 1]}
        }
        mix {
            set n [between 2 5]
            for {set i 0} {$i < $n} {incr i} {
                lappend kids [mixLeaf]
            }
            if {[chance 0.3]} {
                set j [rnd [llength $kids]]
                set g [node group -t [list [text group]] -k [list [mixLeaf] [mixLeaf]]]
                set kids [linsert $kids $j $g]
            }
        }
    }
    node window -t $title -k $kids
}

proc t2t::gen::mixLeaf {} {
    set kind [wpick {button 5 label 4 entry 4 checkbutton 3 radiobutton 1 scale 2 combobox 2
        spinbox 1 progressbar 1 listbox 2 text 2 canvas 1 separator 1}]
    set place [wpick {{} 10 left 1 right 1 top 1 bottom 1 fill 1}]
    switch -- $kind {
        button {return [buttons [wpick {1 3 2 2 3 1}] -p $place]}
        label {return [node label -t [list [text label]] -p $place]}
        entry - combobox - spinbox - scale {
            set f [field]
            dict set f p $place
            return $f
        }
        checkbutton {return [node checkbutton -t [texts check [wpick {1 3 2 1}]] -p $place]}
        radiobutton {return [node radiobutton -t [texts radio [between 2 3]]]}
        progressbar - separator {return [node $kind -p $place]}
        default {return [node $kind -p $place]}
    }
}

# ---------------------------------------------------------------------
# The mentions of a node tree, for the build

proc t2t::gen::mentionList {win} {
    set out {}
    set id 0
    if {[llength [dict get $win t]]} {
        lappend out [dict create id [incr id] kind window texts [dict get $win t] count {} place {} parent root]
        set top $id
    } else {
        set top root
    }
    foreach k [dict get $win k] {mentionsOfNode $k $top out id}
    return $out
}
proc t2t::gen::mentionsOfNode {n parent outv idv} {
    upvar $outv out $idv id
    set kind [dict get $n kind]
    set my [incr id]
    lappend out [dict create id $my kind $kind texts [dict get $n t] count [dict get $n n] \
        place [dict get $n p] parent $parent opts [t2t::dget $n o {}]]
    foreach k [dict get $n k] {mentionsOfNode $k $my out id}
}

# ---------------------------------------------------------------------
# The realizer
#
# A token record is {word tag ptr head}: ptr is "", root, or a symbol
# of a mention head; head is the symbol that this token is the head of,
# or "".

namespace eval t2t::gen {
    # The kind phrases of each kind, checked against kindOf at the start.
    variable phrases {}
    variable impliedOf {tabs tab menubar menu menu item toolbar button buttons button}
}

proc t2t::gen::kindPhrases {kind} {
    variable phrases
    if {![dict exists $phrases $kind]} {
        set ok {}
        set pl {}
        foreach w [dict get $::t2t::kindWords $kind] {
            if {[t2t::kindOf $w 1] ne [list $kind 0]} continue
            lappend ok $w
            if {[t2t::kindOf [plural $w] 1] eq [list $kind 1]} {lappend pl $w}
        }
        dict set phrases $kind:plural $pl
        # The words of a programmer.
        if {$kind in {button label entry checkbutton radiobutton scale combobox spinbox
                progressbar separator notebook}} {
            foreach w [list ttk::$kind "$kind widget"] {
                if {[t2t::kindOf $w] eq $kind} {lappend ok $w}
            }
        }
        dict set phrases $kind $ok
    }
    dict get $phrases $kind
}
# A kind phrase, with weights to the first (most common) words.
proc t2t::gen::kindPhrase {kind} {
    set ps [kindPhrases $kind]
    if {[chance 0.55]} {return [lindex $ps 0]}
    if {[chance 0.5] && [llength $ps] > 1} {return [lindex $ps 1]}
    pick $ps
}
proc t2t::gen::plural {phrase} {
    if {[regexp {^(.*) widget$} $phrase -> b]} {return "$b widgets"}
    set words [split $phrase " "]
    set w [lindex $words end]
    if {[regexp {(s|x|sh|ch)$} $w]} {set w ${w}es} elseif {[regexp {[^aeiou]y$} $w]} {set w [string range $w 0 end-1]ies} else {set w ${w}s}
    join [lreplace $words end end $w] " "
}
proc t2t::gen::article {word} {
    if {[regexp -nocase {^[aeiou]} $word] && ![regexp -nocase {^(u[sn]i|one)} $word]} {return an}
    return a
}

# Records of plain words: tag O.
proc t2t::gen::O {text} {
    lmap w [t2t::tokens $text] {list $w O "" ""}
}
# Records of a span with a B tag and I tags.
proc t2t::gen::span {text b ptr head} {
    set out {}
    set first 1
    foreach w [t2t::tokens $text] {
        if {$first} {
            lappend out [list $w ${b}B $ptr $head]
            set first 0
        } else {
            lappend out [list $w ${b}I "" ""]
        }
    }
    return $out
}
# The records of a kind phrase. The first token is the head of mention
# sym and points to the parent psym.
proc t2t::gen::K {phrase psym sym} {span $phrase K $psym $sym}

# A text, with quotes sometimes.
proc t2t::gen::T {text sym {tag T}} {
    set out {}
    set q [chance 0.12]
    if {$q} {lappend out [list \" O "" ""]}
    lappend out {*}[span $text $tag $sym ""]
    if {$q} {lappend out [list \" O "" ""]}
    return $out
}

# A list of record lists joined with commas and "and".
proc t2t::gen::joinList {items} {
    set n [llength $items]
    if {$n == 0} {return {}}
    if {$n == 1} {return [lindex $items 0]}
    set style [wpick {comma 6 and 3 slash 1}]
    set out {}
    for {set i 0} {$i < $n} {incr i} {
        if {$i > 0} {
            if {$style eq "slash"} {
                lappend out [list / O "" ""]
            } elseif {$i == $n - 1} {
                if {$style eq "comma" && $n > 2 && [chance 0.5]} {lappend out [list , O "" ""]}
                lappend out {*}[O [wpick {and 8 plus 1 {and also} 1}]]
            } else {
                lappend out [list [expr {$style eq "and" ? "and" : ","}] O "" ""]
            }
        }
        lappend out {*}[lindex $items $i]
    }
    return $out
}

# The place phrase of a list of place words, for mention sym.
proc t2t::gen::P {place sym} {
    set p [join $place " "]
    set words [switch -- $p {
        left {pick {{on the left} {to the left} {on the left side} {at the left} {left side}}}
        right {pick {{on the right} {to the right} {on the right side} {at the right} {right aligned}}}
        top {pick {{at the top} {on top} {at the top of the window} {along the top}}}
        bottom {pick {{at the bottom} {on the bottom} {along the bottom} {at the bottom of the window}}}
        fill {pick {{filling the rest} {that fills the rest} {taking the rest of the space} {that expands} {filling the remaining space} {to fill the rest}}}
        {bottom right} {pick {{at the bottom right} {in the bottom right} {bottom right} {at the bottom, right aligned} {on the bottom right}}}
        {bottom left} {pick {{at the bottom left} {in the bottom left} {bottom left}}}
        {bottom center} {pick {{at the bottom center} {centered at the bottom} {at the bottom in the middle}}}
        default {error "no words for the place $p"}
    }]
    set out {}
    foreach w [t2t::tokens $words] {
        set lw [string tolower $w]
        if {[llength [t2t::placeOf $lw]] && $lw ni {the at on in of to side and window}} {
            lappend out [list $w P $sym ""]
        } else {
            lappend out [list $w O "" ""]
        }
    }
    return $out
}

namespace eval t2t::gen {
    variable cues {
        button {{labeled} {that says} {saying} {called} {named} {with the text} {reading}}
        label {{that says} {saying} {with the text} {reading} {showing}}
        checkbutton {{labeled} {that says} {for} {called} {saying}}
        radiobutton {{labeled} {for} {called}}
        field {{for} {labeled} {called} {named} {for the}}
        group {{called} {titled} {named} {labeled}}
    }
}

# The records of a node n with symbol sym, whose parent head is psym.
proc t2t::gen::realize {n psym sym} {
    variable impliedOf; variable cues
    set kind [dict get $n kind]
    set texts [dict get $n t]
    set count [dict get $n n]
    set kids [dict get $n k]
    set place [dict get $n p]
    set out {}
    # A text that names a node of the kind that its parent implies.
    if {[dict get $n implied] && [llength $texts] == 1} {
        lappend out {*}[T [lindex $texts 0] $psym N]
        lset out [lsearch -index 1 $out NB] 3 $sym
        if {[llength $place]} {lappend out {*}[P $place $sym]}
        lappend out {*}[X $n $sym]
        lappend out {*}[realizeKids $n $sym]
        return $out
    }
    set plural [expr {[llength $texts] > 1 || ($count ne "" && $count > 1)}]
    if {$plural} {
        kindPhrases $kind
        set kp [plural [pick [dict get $::t2t::gen::phrases $kind:plural]]]
    } else {
        set kp [kindPhrase $kind]
    }
    set fieldLike [expr {$kind in {entry password combobox spinbox scale progressbar}}]
    set cueSet [expr {$fieldLike ? "field" : ([dict exists $cues $kind] ? $kind : "")}]
    set placeFirst [expr {[llength $place] && "fill" ni $place && [chance 0.15]}]
    if {$placeFirst} {
        lappend out {*}[P $place $sym]
        if {[chance 0.5]} {lappend out [list , O "" ""]}
    }
    if {[llength $texts] == 0} {
        if {$count ne "" && $count > 1} {
            lappend out [list [pick [countWords $count]] C $sym ""]
        } elseif {!$plural} {
            if {[chance 0.85]} {lappend out {*}[O [article $kp]]}
        }
        lappend out {*}[K $kp $psym $sym]
    } elseif {[llength $texts] == 1} {
        set t [lindex $texts 0]
        set style [wpick [list before 5 cue [expr {$cueSet ne "" ? 4 : 0}] after 2]]
        switch -- $style {
            before {
                set tt [expr {$kind in {button tab menu item} ? $t : [casing $t]}]
                lappend out {*}[O [article $tt]] {*}[T $tt $sym] {*}[K $kp $psym $sym]
            }
            cue {
                lappend out {*}[O [article $kp]] {*}[K $kp $psym $sym]
                lappend out {*}[O [pick [dict get $cues $cueSet]]] {*}[T $t $sym]
            }
            after {
                lappend out {*}[O [article $kp]] {*}[K $kp $psym $sym] {*}[T $t $sym]
            }
        }
    } else {
        set items [lmap t $texts {T $t $sym}]
        set style [wpick {before 5 cue 3 colon 2}]
        if {$count ne "" && $count > 1} {set style colon}
        switch -- $style {
            before {
                lappend out {*}[joinList $items] {*}[K $kp $psym $sym]
            }
            cue {
                lappend out {*}[K $kp $psym $sym]
                lappend out {*}[O [pick {{for} {labeled} {called} {named} {:}}]] {*}[joinList $items]
            }
            colon {
                if {[chance 0.6]} {
                    lappend out [list [pick [countWords [llength $texts]]] C $sym ""]
                }
                lappend out {*}[K $kp $psym $sym] [list : O "" ""] {*}[joinList $items]
            }
        }
    }
    if {[llength $place] && !$placeFirst} {lappend out {*}[P $place $sym]}
    lappend out {*}[X $n $sym]
    lappend out {*}[realizeKids $n $sym]
    return $out
}

# The words of the widget options of a node: a connective, then one
# span for each option.
proc t2t::gen::X {n sym} {
    set o [t2t::dget $n o {}]
    if {![dict size $o]} {return {}}
    set kind [dict get $n kind]
    set items {}
    dict for {k v} $o {
        set ws [t2t::opt::words [optKind $n] $k $v]
        set r {}
        set first 1
        foreach w $ws {
            lappend r [list $w [expr {$first ? "XB" : "XI"}] [expr {$first ? $sym : ""}] ""]
            set first 0
        }
        lappend items $r
    }
    concat [O [wpick {, 3 with 4 {that is} 1 {, with} 2 ( 0}]] [joinList $items]
}

# The kind of a node for its options: the kind that the build gives.
proc t2t::gen::optKind {n} {
    set kind [dict get $n kind]
    if {$kind eq "form"} {return col}
    if {$kind eq "entry" && [regexp -nocase {\m(password|passphrase|pin)\M} [lindex [dict get $n t] 0]]} {return password}
    return $kind
}

# Gives each node widget options with a probability, from the option
# table of its kind. Tabs, menus, and items get none: a request names
# them in a list.
proc t2t::gen::addOptions {n p} {
    set kind [dict get $n kind]
    if {$kind ni {window tab menu item} && [chance $p]} {
        set ok [optKind $n]
        set opts [t2t::opt::optionsOf $ok]
        set o {}
        set k [wpick {1 6 2 3 3 1}]
        for {set i 0} {$i < $k && [llength $opts]} {incr i} {
            set name [pick $opts]
            if {[dict exists $o $name]} continue
            set v [t2t::opt::drawValue $ok $name]
            # A value that the emitter writes anyway is no option.
            lassign [t2t::emitDefaults $ok [lindex [dict get $n t] 0] ""] cmd defs
            if {[dict exists $defs $name] && [dict get $defs $name] eq $v} continue
            dict set o $name $v
        }
        dict set n o $o
    }
    dict set n k [lmap c [dict get $n k] {addOptions $c $p}]
    return $n
}

proc t2t::gen::casing {t} {
    if {[chance 0.5]} {return [string tolower $t]}
    return $t
}
proc t2t::gen::countWords {n} {
    switch -- $n {
        1 {return {one 1}}
        2 {return {two 2 two}}
        3 {return {three 3 three}}
        4 {return {four 4}}
        5 {return {five 5}}
        default {return [list $n]}
    }
}

# The children of a node, after "with" or a colon.
proc t2t::gen::realizeKids {n sym} {
    set kids [dict get $n k]
    if {![llength $kids]} {return {}}
    set items {}
    set i 0
    foreach k $kids {lappend items [realize $k $sym $sym.[incr i]]}
    set out [O [wpick {with 8 containing 2 {that has} 2 : 2 {that contains} 1}]]
    concat $out [joinList $items]
}

# Marks each node with implied 1 when it names a child of the kind
# that its parent implies, and the request writes it as a bare text.
proc t2t::gen::markImplied {n parentKind} {
    variable impliedOf
    set imp 0
    if {[dict exists $impliedOf $parentKind] && [dict get $impliedOf $parentKind] eq [dict get $n kind]
            && [llength [dict get $n t]] == 1 && [dict get $n n] eq "" && [chance 0.7]} {
        set imp 1
    }
    dict set n implied $imp
    dict set n k [lmap k [dict get $n k] {markImplied $k [dict get $n kind]}]
    return $n
}

# The frame of a request.
proc t2t::gen::frame {} {
    wpick {
        {} 6 {make me} 3 {make} 2 {i need} 3 {I want} 2 {create} 3 {build} 2 {give me} 2
        {can you make} 2 {please make} 1 {design} 1 {show} 1 {i'd like} 1 {generate} 1
        {make a window with} 0 {UI:} 1 {need} 1 {lay out} 1
    }
}

# A request for a window node: its records.
proc t2t::gen::request {win} {
    set win [markImplied $win window]
    set out {}
    set f [frame]
    if {$f ne ""} {lappend out {*}[O $f]}
    set kids [dict get $win k]
    set title [dict get $win t]
    # Settings windows and tabs sometimes go by reference: the names
    # first, then a sentence for each tab.
    set useWin [expr {[llength $title] || [chance 0.25]}]
    if {$useWin} {
        set wp [kindPhrase window]
        if {[llength $title]} {
            set t [lindex $title 0]
            if {[chance 0.7]} {
                lappend out {*}[O [article $t]] {*}[T [casing $t] w] {*}[K $wp root w]
            } else {
                lappend out {*}[O [article $wp]] {*}[K $wp root w] {*}[O [pick {called titled named}]] {*}[T $t w]
            }
        } else {
            lappend out {*}[O [article $wp]] {*}[K $wp root w]
        }
        set psym w
    } else {
        set psym root
    }
    set items {}
    set later {}
    set i 0
    foreach k $kids {
        set sym k[incr i]
        if {[dict get $k kind] eq "tabs" && [chance 0.5]} {
            # Tabs by reference.
            lassign [refStyle $k $psym $sym] head rest
            lappend items $head
            lappend later {*}$rest
        } elseif {[dict get $k kind] eq "menubar" && [chance 0.4]} {
            lassign [refStyle $k $psym $sym] head rest
            lappend items $head
            lappend later {*}$rest
        } else {
            lappend items [realize $k $psym $sym]
        }
    }
    if {$useWin} {
        lappend out {*}[O [wpick {with 6 containing 1 {that has} 2 : 2}]]
    } elseif {$f ne "" && [chance 0.3]} {
        lappend out {*}[O [wpick {{a window with} 4 {a screen with} 2 {a UI with} 1 {an app with} 1}]]
    }
    lappend out {*}[joinList $items]
    foreach s $later {
        lappend out [list [pick {; . ,}] O "" ""] {*}$s
    }
    if {[chance 0.2]} {lappend out [list [pick {. ! .}] O "" ""]}
    return $out
}

# A container whose children go by reference: the head phrase names the
# children, and each child with children gets a sentence of its own.
proc t2t::gen::refStyle {n psym sym} {
    set kind [dict get $n kind]
    set kids [dict get $n k]
    set names {}
    set i 0
    foreach k $kids {
        set ks $sym.[incr i]
        lappend names [list $k $ks]
    }
    set out {}
    set kp [kindPhrase $kind]
    set items [lmap pair $names {
        lassign $pair k ks
        set r [T [lindex [dict get $k t] 0] $sym N]
        lset r [lsearch -index 1 $r NB] 3 $ks
        set r
    }]
    lappend out {*}[O [article $kp]] {*}[K $kp $psym $sym] {*}[X $n $sym]
    lappend out {*}[O [pick {with {:} {for}}]] {*}[joinList $items]
    set rest {}
    foreach pair $names {
        lassign $pair k ks
        set kk [dict get $k k]
        if {![llength $kk]} continue
        set name [lindex [dict get $k t] 0]
        set rsym ref:$ks
        set s {}
        set j 0
        set items [lmap c $kk {realize $c $rsym $ks.[incr j]}]
        switch -- [wpick {has 4 colon 2 in 2 the 2}] {
            has {lappend s {*}[span $name R "" $rsym] {*}[O [pick {has {gets} {should have}}]] {*}[joinList $items]}
            colon {lappend s {*}[span $name R "" $rsym] [list : O "" ""] {*}[joinList $items]}
            in {lappend s {*}[O [pick {in {under} {on}}]] {*}[span $name R "" $rsym] [list , O "" ""] {*}[joinList $items]}
            the {
                set noun [expr {[dict get $k kind] eq "menu" ? "menu" : [pick {tab page}]}]
                lappend s {*}[O the] {*}[span $name R "" $rsym] {*}[O $noun] {*}[O has] {*}[joinList $items]
            }
        }
        lappend rest $s
    }
    list $out $rest
}

# Typos on long plain words and kind words: a swap, a drop, a double,
# or a near key.
proc t2t::gen::typo {w} {
    set n [string length $w]
    set i [rnd [expr {$n - 1}]]
    switch -- [rnd 4] {
        0 {return [string replace $w $i [expr {$i+1}] "[string index $w [expr {$i+1}]][string index $w $i]"]}
        1 {return [string replace $w $i $i]}
        2 {return [string replace $w $i $i "[string index $w $i][string index $w $i]"]}
        3 {
            set near {a s s d d f e r r t i o o p n m m n l k u i t y}
            set c [string index $w $i]
            if {[dict exists $near $c]} {return [string replace $w $i $i [dict get $near $c]]}
            return [string replace $w $i $i]
        }
    }
}

# Turns records into a labeled request.
proc t2t::gen::finish {recs} {
    # Typos on plain words and kind words of 4 letters or more.
    set cand {}
    set i 0
    foreach r $recs {
        lassign $r w tag
        if {[string length $w] >= 5 && [string is alpha $w] && ($tag eq "O" ||
                ($tag eq "KB" && [lindex $recs [expr {$i+1}] 1] ne "KI"))} {lappend cand $i}
        incr i
    }
    set ntypo 0
    if {[llength $cand] && [chance 0.15]} {incr ntypo}
    if {$ntypo && [chance 0.4]} {incr ntypo}
    for {set k 0} {$k < $ntypo} {incr k} {
        set j [pick $cand]
        set r [lindex $recs $j]
        set w [typo [lindex $r 0]]
        # A typo of a kind word must keep its kind, and a plain word
        # must not become a word of the lexicon.
        if {[lindex $r 1] eq "KB"} {
            if {[t2t::kindOf $w 1] ne [t2t::kindOf [lindex $r 0] 1]} continue
        } elseif {[t2t::kindOf $w] ne "" || [llength [t2t::placeOf $w]] || [t2t::countOf $w] ne ""} {
            continue
        }
        lset recs $j 0 $w
    }
    # The first letter upper sometimes.
    if {[chance 0.3]} {
        set w [lindex $recs 0 0]
        lset recs 0 0 "[string toupper [string index $w 0]][string range $w 1 end]"
    }
    # The heads, then the parents.
    set heads {}
    set i 1
    foreach r $recs {
        set h [lindex $r 3]
        if {$h ne ""} {dict set heads $h $i}
        incr i
    }
    set toks {}; set tags {}; set parents {}
    foreach r $recs {
        lassign $r w tag ptr
        lappend toks $w
        lappend tags $tag
        if {$tag in {KB NB RB TB P C XB}} {
            if {$ptr eq "root" || ($tag eq "RB")} {
                lappend parents [expr {$tag eq "RB" ? -1 : 0}]
            } elseif {[dict exists $heads $ptr]} {
                lappend parents [dict get $heads $ptr]
            } else {
                error "no head for $ptr"
            }
        } else {
            lappend parents -1
        }
    }
    set text [t2t::joinWords $toks]
    # Quotes: no space inside.
    regsub -all {" ([^"]*) "} $text {"\1"} text
    dict create text $text toks $toks tags $tags parents $parents
}

# Leaves out the parts that a short request can leave out.
proc t2t::gen::shorten {n p} {
    set kids {}
    foreach k [dict get $n k] {
        if {[dict get $k opt] && [chance $p]} continue
        lappend kids [shorten $k $p]
    }
    dict set n k $kids
    return $n
}

# ---------------------------------------------------------------------
# The samples

# A sample: the window node, the gold tree, its shape, and NREQ requests.
proc t2t::gen::sample {seed index {nreq 1}} {
    seed $seed $index
    set win [addOptions [window [pattern]] 0.3]
    set tree [t2t::build [mentionList $win]]
    set shape [t2t::shape $tree]
    set reqs {}
    for {set r 0} {$r < $nreq} {incr r} {
        set w [expr {[chance 0.3] ? [shorten $win 0.6] : $win}]
        set req [finish [request $w]]
        # The gold is the tree of the words of the request.
        dict set req gold [t2t::build [t2t::mentions [dict get $req toks] [dict get $req tags] [dict get $req parents]]]
        dict set req plan [t2t::build [mentionList $w]]
        lappend reqs $req
    }
    dict create tree $tree shape $shape held [heldOut $shape] reqs $reqs win $win
}

proc t2t::gen::heldOut {shape} {expr {[t2t::hash $shape] % 10 == 0}}

# The train stream: the sample at INDEX, or "" when its shape or the
# shape of a request is held out.
proc t2t::gen::train {seed index {nreq 1}} {
    variable mode train
    # A sample whose words do not read back is left out (t2t.tcl check
    # counts them).
    if {[catch {sample $seed $index $nreq} s]} {return ""}
    if {[dict get $s held]} {return ""}
    set reqs {}
    foreach r [dict get $s reqs] {
        if {![heldOut [t2t::shape [dict get $r gold]]]} {lappend reqs $r}
    }
    if {![llength $reqs]} {return ""}
    dict set s reqs $reqs
    return $s
}

# A held-out set: N requests from samples of seed with a held-out shape.
proc t2t::gen::heldSet {seed n} {
    variable mode test
    set out {}
    for {set i 0} {[llength $out] < $n} {incr i} {
        if {[catch {sample $seed $i 1} s]} continue
        if {![dict get $s held]} continue
        set r [lindex [dict get $s reqs] 0]
        if {![heldOut [t2t::shape [dict get $r gold]]]} continue
        lappend out [list [dict get $r text] [dict get $r gold]]
    }
    set mode train
    return $out
}
