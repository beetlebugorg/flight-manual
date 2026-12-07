# SPDX-License-Identifier: MIT
#
# The synthetic data of text to UI. Each example is a request made from
# pieces of phrases, with the tag of each token and the gold program.
# Each pool of pieces is split in two: the train pieces and the held-out
# pieces. A train example uses only train pieces and train texts. A
# held-out example uses at least one held-out piece, and its texts come
# from a separate list, so the test measures phrasings and words that
# the model and the rules never saw.

namespace eval gen {
    variable seed 1
    # The count of examples whose option words the strip does not find.
    variable misses 0
    variable missLog {}
    # Pools: each entry is a phrase with the slots {K} {T} {C} {S} {B}.
    variable frames {
        {make me X} {make X} {create X} {i want X} {i need X} {give me X}
        {show me X} {show X} {add X} {build X} {draw X} {can you make X}
        {please make X} {X please} {X} {put X} {i'd like X} {generate X}
        {render X} {place X} {could you create X} {make a window with X}
        {i want to see X} {display X} {let me have X} {new X} {make me X please}
        {we need X} {how about X} {mock up X}
    }
    # Filler words around the frame: a word before it, and a phrase
    # after it. A text that ends a request must not take them in.
    variable openers {{hi ,} {well ,} {alright ,} {hello ,} {hmm ,} {right ,}}
    variable enders {please thanks too {for the form} {in my window} {when you can} {thank you}
        {if you can} {on the page} {right away} {for me} {for my page}
        {, thank you} {for the dialog} {in the corner} {at the top}
        {for my settings} {, cheers} {for a test} {please and thanks}
        {in my tool}}
    variable texts {
        {that says T} {saying T} {with the word T} {with the words T}
        {with the text T} {labeled T} {labelled T} {called T} {named T}
        {reading T} {that reads T} {with T on it} {with T written on it}
        {T} {with the label T} {with caption T} {showing T} {displaying T}
        {that shows T} {with text T} {titled T} {that has T on it}
        {with the title T} {which says T} {marked T} {with T in it}
    }
    # Color, size, and weight before the kind, or after the widget.
    variable colorPre {{C} {C colored} {C coloured} {bright C} {C color}}
    variable colorPost {{in C} {colored C} {that is C} {with a C background}
        {in the color C} {and make it C} {, C} {painted C} {with C color}
        {in a C color} {make it C}}
    variable sizePre {{S}}
    variable sizePost {{that is S} {in a S size} {and make it S} {S size}}
    variable weightPre {{B}}
    variable weightPost {{in B} {with B text} {B text} {with a B font} {in B font}}
    # The words of the slots.
    variable kindW {
        button {button button button btn {push button} pushbutton}
        label {label label caption {text label}}
        entry {entry {text field} {text box} textbox {input field} {input box} input field}
        checkbutton {checkbox {check box} checkbutton {tick box}}
        radiobutton {{radio button} radio radiobutton {option button}}
        scale {slider scale {range slider}}
        text {{text area} textarea {text editor} {text area}}
        spinbox {spinbox {spin box} spinner {number field} {number box} stepper {number input} spinbox}
        combobox {dropdown {combo box} combobox {drop down} {select box} {dropdown list} dropdown {choice box}}
        listbox {listbox {list box} {scrolling list} listbox}
        progressbar {{progress bar} progressbar {loading bar} {progress meter} {progress bar} {progress indicator}}
        labelframe {{group box} labelframe {label frame} {labeled frame} {group box} fieldset}
        frame {frame panel {empty frame} frame}
        separator {separator divider {divider line} separator {separator line}}
    }
    variable colorW {red orange yellow green teal blue purple pink gray grey
        black white brown violet cyan crimson}
    variable sizeW {big large huge giant small tiny little mini}
    variable weightW {bold bold bolded heavy}
    # A second widget after the first: R is the relation phrase that
    # points back at the first widget. W is the second widget.
    variable tails {
        {and W R} {with W R} {, W R} {. put W R} {. add W R} {and put W R}
        {plus W R} {and R W} {, R W} {. R , W} {then W R} {. also W R}
        {and add W R} {and also W R} {, and W R}
    }
    variable relTail {
        below {underneath {under it} {below it} {beneath it} {under that}
            {below that} {at the bottom} {underneath it} below under
            {right under it} {beneath} {under the first one} {down below}}
        above {{above it} {on top of it} {over it} above {on top}
            {above that} {over that} {on top of that} {up above}}
        left {{to the left of it} {on the left} {left of it} {to its left}
            {on its left} {to the left} {before it} {left of that} {at its left}}
        right {{to the right of it} {next to it} {beside it} {on the right}
            {to its right} {on its right} {to the right} {after it} {beside that}
            {alongside it} {next to that} {by its side} {alongside} {right of it}
            {beside} {at its right}}
    }
    # A relation between the two widgets: W1 R W2. The value is the place
    # of W2 next to W1.
    variable relBetween {
        below {above {on top of} over {up above} {just above} {on top of}}
        above {below under beneath underneath {just below} {right under} {under}}
        right {{to the left of} {left of} {next to} {beside} {alongside} {by}
            {on the left of} {left of}}
        left {{to the right of} {right of} {on the right of} {right of}}
    }
    # The text of a second widget with no kind: the kind is label.
    variable bareText {{the words T} {the word T} {the text T} {T} {some text T}
        {the caption T} {text saying T} {the phrase T}}
    variable trainTexts {
        Action Save Cancel OK Submit Hello Start Stop Next Back Login
        Logout Send Open Close Delete Edit Search Help Quit Accept Decline
        Yes No Continue Retry Refresh Upload Download Print Share Settings
        Menu Home Profile Play Pause Volume Name Email Password Username
        {Sign in} {Sign up} {Log out} {Hello world} {Click me} {Press here}
        {Go back} {Learn more} {Read more} {Try again} {Buy now} {Add item}
        {Remember me} Agree Subscribe Notifications Brightness Speed Size
        Welcome Status Ready Done Total Price Address City Phone Comment
        apply cancel ok hi ok! {Save changes} {Dark mode} {Turn on}
        Red Big {Blue team} Bold {It is free} {Not now} {Tell me more}
        {Yes please} {Black and white} {Red alert} {White paper} {Big deal}
        {Button up} {Label maker} {Check in} {Radio on} {Left} {Right}
        {Under construction} {Over and out} {Next step} {Go to top}
        {What is this?} {I agree} {Pay $5} {v2.0} {50%} {Step 1 of 3}
        {Red light} {Night light} {Big top} {Small talk} {White noise}
        {Blue sky} {Tiny house} {Light mode} {Bold move} {Left side}
        {Top ten} {Gray area} {Large print} {Huge win} {Pink panther}
        {Little help} {Over here} {Up next} {Below zero}
    }
    variable testTexts {
        foobar Launch Reset Confirm Proceed Finish Exit Toggle Enable
        Disable Archive Export Import Rename Duplicate Sync Connect Count
        {Play again} {Check out} {Open file} {Show more} {Get started}
        {Sign out} {Join now} {Keep me posted} Temperature Brightness2
        Score Level Username2 {Your name} Notes Feedback Greeting Hello!
        Orders Inbox Draft baz qux zork {Green light} Small Tiny {Black box}
        Accept? Ahoy Zoom Mute Volume2 {Next page} Recent Favorites
    }
}

# The options of a widget (lex.tcl): the phrases before the kind word
# and after the widget, with N for a number. The words of an option
# have the tag X: the strip of the options takes them out before the
# model reads the request, so the model trains on the request without
# them.
namespace eval gen {
    variable optPre {
        disabled {disabled disabled inactive {grayed out} {greyed out} disabled}
        width {wide narrow wide}
        padding {padded}
        look {classic {old style} classic {old-style} classic {plain tk}}
    }
    variable optPost {
        disabled {{, disabled} {that is disabled} {which is grayed out} {and disabled}
            {, not clickable} {that is inactive} {, greyed out} {and not enabled}}
        width {{width N} {with width N} {N characters wide} {N wide} {with a width of N}
            {, width N} {N chars wide} {that is N wide}}
        padding {{with padding} {with some padding} {with padding N} {with lots of padding}
            {with N px padding} {, padded} {with extra padding} {with a little padding}}
        look {{in classic style} {, classic look} {in old style} {, classic}
            {in the classic look} {with no ttk}}
        lines {{with N lines} {N lines tall} {with N rows} {, N lines} {that is N lines high}
            {with height N}}
        range {{from A to B} {between A and B} {with min A and max B} {from A to B}
            {ranging from A to B} {, A to B} {with a range of A to B} {from A through B}}
        step {{in steps of N} {step N} {with step N} {in increments of N}}
        value {{set to N} {starting at N} {with value N} {at N} {with default N} {, value N}}
    }
    variable entryShow {{password field} {password entry} {password input} {password field}
        {password textbox} {password input}}
    variable multiline {{multiline text box} {multi-line text field} {multiline text field}
        {multiline input} {multi-line text box}}
}

# The phrase of an option: its tokens with the tag X, and the numbers.
proc gen::optPhrase {phrase vals} {
    set out {}
    foreach t [t2u::tokens $phrase] {
        if {[dict exists $vals $t]} {set t [dict get $vals $t]}
        lappend out [list $t X]
    }
    return $out
}

# The phrase of one option of the option table, and its gold value:
# {where tokens key value}. where is pre (before the kind word) or post
# (after the widget). With no option, gives "".
namespace eval gen {
    variable anchorWords {n {n north top} ne {ne northeast {top right}} e {e east right}
        se {se southeast {bottom right}} s {s south bottom} sw {sw southwest {bottom left}}
        w {w west left} nw {nw northwest {top left}} center {center centre middle}}
}
proc gen::tableOption {name e} {
    variable anchorWords
    set type [dict get $e type]
    if {$type in {"" slot}} {return ""}
    if {$type eq "list"} {
        set v [pool [dict get $e values]]
        set surf "[join [lrange $v 0 end-1] {, }] and [lindex $v end]"
        return [list post [optPhrase "with [pool [dict get $e phrases]] $surf" {}] $name $v]
    }
    if {$type eq "boolean"} {
        if {[t2u::dget $e off {}] ne "" && [chance 0.4]} {
            return [list post [optPhrase "with [pool [dict get $e off]]" {}] $name 0]
        }
        return [list post [optPhrase [pool [dict get $e phrases]] {}] $name 1]
    }
    set adj [t2u::dget $e adj {}]
    if {[llength $adj] && [chance 0.3]} {
        set i [expr {2 * int([rand] * [llength $adj] / 2)}]
        return [list pre [optPhrase [lindex $adj $i] {}] $name [lindex $adj $i+1]]
    }
    set v [pool [dict get $e values]]
    set gold $v
    set surf $v
    if {$type eq "color"} {set gold [t2u::colorOf $v]}
    if {$type eq "anchor"} {set surf [pool [dict get $anchorWords $v]]}
    if {$type eq "string" && [llength $v] > 1} {set surf "\"$v\""}
    variable noBackground
    if {$name eq "background" && $noBackground} {return ""}
    if {$name eq "background"} {
        return [list post [optPhrase "with [pool [dict get $e phrases]] V" [list V $v]] background $gold]
    }
    set post [t2u::dget $e post {}]
    if {[llength $post] && [chance 0.35] && [regexp {^[0-9]+$} $v]} {
        return [list post [optPhrase "with a V [pool $post]" [list V $v]] $name $gold]
    }
    set ph [pool [dict get $e phrases]]
    set con [pool {with with , and {that has}}]
    set out [optPhrase "$con $ph" {}]
    foreach t [t2u::tokens $surf] {lappend out [list $t X]}
    list post $out $name $gold
}

# The options of a kind in the option table, with an English.
namespace eval gen::opts {}
proc gen::opts::entryFor {kind name} {
    foreach c [dict get $::t2u::kindCmds $kind] {
        if {[dict exists $::t2u::options $c $name]} {return [dict get $::t2u::options $c $name]}
    }
}
proc gen::kindOptions {kind} {
    set out {}
    foreach c [dict get $::t2u::kindCmds $kind] {
        dict for {name e} [dict get $::t2u::options $c] {
            if {[dict get $e type] ni {"" slot} && $name ni $out} {lappend out $name}
        }
    }
    return $out
}

# The options of a spec of KIND: {gold pre post kindWords}.
proc gen::options {kind kw} {
    variable optPre; variable optPost; variable entryShow; variable multiline
    set gold {}
    set pre {}
    set post {}
    set prePost {disabled 0.07 width 0.05 padding 0.04 look 0.04}
    foreach {k p} $prePost {
        if {![chance $p]} continue
        if {$k eq "padding" && $kind ni {button label checkbutton radiobutton entry}} continue
        # A label, a progress bar, and a frame have no state to turn off.
        if {$k eq "disabled" && $kind in {label progressbar labelframe frame separator}} continue
        if {$k eq "width" && $kind eq "separator"} continue
        set n [pick {8 10 12 15 20 25 30 40}]
        if {[chance 0.35] && [dict exists $optPre $k]} {
            set ph [pool [dict get $optPre $k]]
            set v [dict get {disabled 1 wide 30 narrow 8 padded 12 classic classic {old style} classic old-style classic {plain tk} classic} [expr {$k eq "disabled" ? "disabled" : $ph}]]
            lappend pre [optPhrase $ph {}]
        } else {
            set ph [pool [dict get $optPost $k]]
            switch -- $k {
                disabled {set v 1}
                width {set v $n}
                look {set v classic}
                padding {
                    set v [expr {[string match *lots* $ph] || [string match *extra* $ph] ? 20 :
                        [string match *little* $ph] ? 4 : [string match *N* $ph] ? $n : 12}]
                }
            }
            lappend post [optPhrase $ph [list N $n]]
        }
        if {$k eq "disabled"} {set k state; set v disabled}
        dict set gold $k $v
    }
    # One or two options of the table, in the train data and the tests.
    if {[chance 0.3]} {
        set names [kindOptions $kind]
        foreach k [lrange {1 2} 0 [expr {[chance 0.3] ? 1 : 0}]] {
            set name [pick $names]
            if {[dict exists $gold $name]} continue
            set e [opts::entryFor $kind $name]
            set r [tableOption $name $e]
            if {$r eq ""} continue
            lassign $r where toks key val
            # The state active is only of a button, a label, a check box,
            # and a radio button.
            if {$key eq "state" && $val eq "active" && $kind ni {button label checkbutton radiobutton}} continue
            if {$key eq "state" && $val eq "readonly" && $kind ni {entry spinbox combobox}} continue
            if {$where eq "pre"} {lappend pre $toks} else {lappend post $toks}
            dict set gold $key $val
        }
    }
    if {$kind eq "entry" && [chance 0.25]} {
        set kw [pool $entryShow]
        dict set gold show *
    }
    if {$kind eq "text" && [chance 0.2]} {
        set kw [pool $multiline]
        dict set gold height 5
    }
    if {$kind eq "text" && [chance 0.3]} {
        set n [pick {3 4 5 6 8 10 12}]
        lappend post [optPhrase [pool [dict get $optPost lines]] [list N $n]]
        dict set gold height $n
    }
    if {$kind eq "spinbox"} {
        if {[chance 0.5]} {
            set a [pick {0 0 1 1 5 10 -10}]
            set b [expr {$a + [pick {5 9 10 20 50 99 100}]}]
            lappend post [optPhrase [pool [dict get $optPost range]] [list A $a B $b]]
            dict set gold from $a
            dict set gold to $b
        }
        if {[chance 0.2]} {
            set n [pick {1 2 5 10}]
            lappend post [optPhrase [pool [dict get $optPost step]] [list N $n]]
            dict set gold increment $n
        }
        if {[chance 0.3]} {
            set n [pick {1 3 5 7 10 42}]
            lappend post [optPhrase [pool [dict get $optPost value]] [list N $n]]
            dict set gold value $n
        }
    }
    # The range and the value of a slider, and the value and the top of a
    # progress bar.
    if {$kind eq "scale" && [chance 0.4]} {
        set a [pick {0 0 1 10 -50}]
        set b [expr {$a + [pick {10 50 100 100 200}]}]
        lappend post [optPhrase [pool [dict get $optPost range]] [list A $a B $b]]
        dict set gold from $a
        dict set gold to $b
    }
    if {$kind in {scale progressbar} && [chance 0.35]} {
        set n [pick {10 25 30 50 75}]
        lappend post [optPhrase [pool [dict get $optPost value]] [list N $n]]
        dict set gold value $n
    }
    if {$kind eq "progressbar" && [chance 0.25] && ![dict exists $gold maximum]} {
        lassign [tableOption maximum [opts::entryFor progressbar maximum]] where toks key val
        lappend post $toks
        dict set gold maximum $val
    }
    # The items of a dropdown and a listbox.
    if {$kind in {combobox listbox} && [chance 0.5] && ![dict exists $gold values]} {
        lassign [tableOption values [t2u::opts::entryOf values]] where toks key val
        lappend post $toks
        dict set gold values $val
    }
    # The words of a multiline or password kind hold the option words.
    list $gold $pre $post $kw
}

# A deterministic random stream (xorshift).
proc gen::rand {} {
    variable seed
    set x $seed
    set x [expr {($x ^ ($x << 13)) & 0xffffffff}]
    set x [expr {$x ^ ($x >> 17)}]
    set x [expr {($x ^ ($x << 5)) & 0xffffffff}]
    set seed $x
    expr {$x / 4294967296.0}
}
proc gen::pick {l} {lindex $l [expr {int([rand] * [llength $l])}]}
proc gen::chance {p} {expr {[rand] < $p}}

# The split of a pool: the entries at index i with i % 3 == 2 are the
# held-out entries. hold is 0 for the train entries, 1 for any entry.
proc gen::pool {l} {
    variable mode
    variable usedHeld
    if {$mode eq "train"} {
        set out {}
        set i 0
        foreach e $l {if {$i % 3 != 2} {lappend out $e}; incr i}
        return [pick $out]
    }
    set i [expr {int([rand] * [llength $l])}]
    if {$i % 3 == 2} {set usedHeld 1}
    lindex $l $i
}

# The tokens and tags of a phrase with slots. Slot values are lists of
# words. tagged is a dict of slot -> {words tag}.
proc gen::fill {phrase slots} {
    set out {}
    foreach tok [t2u::tokens $phrase] {
        if {[dict exists $slots $tok]} {
            lassign [dict get $slots $tok] words tag
            foreach w $words {lappend out [list $w $tag]}
        } else {
            lappend out [list $tok O]
        }
    }
    return $out
}

# The phrase of one widget. spec has kind (or "" for a bare text), text,
# color, size, weight, and the surface words of each slot.
proc gen::widgetPhrase {n spec} {
    variable texts; variable colorPre; variable colorPost; variable sizePre
    variable sizePost; variable weightPre; variable weightPost; variable bareText
    dict with spec {}
    set textSlot [list $textW T$n]
    if {$quote && $textW ne ""} {set textSlot [list [list \" {*}$textW \"] T$n]}
    if {$kindW eq ""} {
        set p [gen::fill [pool $bareText] [dict create T $textSlot]]
        # "small text Exit", "gray text Need help?": the adjectives before
        # the word text, in the train data only.
        variable mode
        if {$sizeW ne "" || ($colorW ne "" && $mode eq "train" && [chance 0.4])} {
            set p {}
            if {$sizeW ne ""} {lappend p [list $sizeW S$n]}
            if {$colorW ne ""} {lappend p [list $colorW C$n]; set colorW ""}
            lappend p {*}[gen::fill [pool {{text T} {the text T} {words T} {the words T}}] [dict create T $textSlot]]
            if {[lindex $p 0 0] in {text words}} {set p [linsert $p 0 [list [pool {a some {} the}] O]]}
            set p [lmap t $p {if {[lindex $t 0] eq ""} continue; set t}]
        }
        # A bare text can have a color after it.
        if {$colorW ne ""} {
            lappend p {*}[gen::fill [pool $colorPost] [dict create C [list $colorW C$n]]]
        }
        set p [lmap t $p {if {[lindex $t 0] eq "\""} {list \" O} else {set t}}]
        return [mark $n $p]
    }
    set pre {}
    set post {}
    # The order of the adjectives: size, weight, color.
    if {$sizeW ne ""} {
        if {[chance 0.6]} {lappend pre [gen::fill [pool $sizePre] [dict create S [list $sizeW S$n]]]} else {
            lappend post [gen::fill [pool $sizePost] [dict create S [list $sizeW S$n]]]}
    }
    if {$weightW ne ""} {
        if {[chance 0.5]} {lappend pre [gen::fill [pool $weightPre] [dict create B [list $weightW B$n]]]} else {
            lappend post [gen::fill [pool $weightPost] [dict create B [list $weightW B$n]]]}
    }
    if {$colorW ne ""} {
        if {[chance 0.6]} {lappend pre [gen::fill [pool $colorPre] [dict create C [list $colorW C$n]]]} else {
            lappend post [gen::fill [pool $colorPost] [dict create C [list $colorW C$n]]]}
    }
    set art [pool {a a a an one {} the}]
    if {$art eq "an" && ![regexp {^[aeiou]} [lindex $pre 0 0 0][lindex $kindW 0]]} {set art a}
    set out {}
    foreach a $art {lappend out [list $a O]}
    foreach p $optPre {lappend out {*}$p}
    foreach p $pre {lappend out {*}$p}
    # The text before the kind word: "a red Stop button".
    variable mode
    set before [expr {$mode eq "train" && $textW ne "" && !$quote && [llength $textW] <= 3 && [chance 0.15]}]
    if {$before} {foreach w $textW {lappend out [list $w T$n]}}
    foreach w $kindW {
        set lw [string tolower $w]
        lappend out [list $w [expr {$lw in {password multiline multi-line} ? "X" : "K$n"}]]
    }
    set tp {}
    if {$textW ne "" && !$before} {set tp [gen::fill [pool $texts] [dict create T $textSlot]]}
    # The text before or after the post adjectives.
    if {[chance 0.5]} {set parts [list $tp {*}$post]} else {set parts [list {*}$post $tp]}
    foreach p $parts {lappend out {*}$p}
    foreach p $optPost {lappend out {*}$p}
    mark $n [lmap t $out {if {[lindex $t 0] eq "\""} {list \" O} else {set t}}]
}

# The first token of the phrase of the second widget gets a third item 1.
proc gen::mark {n p} {
    if {$n == 2 && [llength $p]} {lset p 0 [list {*}[lrange [lindex $p 0] 0 1] 1]}
    return $p
}

# A made-up text of 1 to 3 words, for the train data: so the model
# learns to copy a text from its place, and not from its word.
# A text of 2 or 3 common words, such as "Keep my place": the model
# learns to copy a text to its end, also when its words are common. The
# words of the held-out texts are not in the list.
namespace eval gen {
    variable common {
        my the your to of for and in on up all new get set make take give
        let go come see look find hide close stop turn run save load send
        read write add remove clear pick choose log leave stay wait try buy
        sell pay order book call text mail note list page item folder photo
        music video game map time date day week year home work help info news
        shop cart account team user friend family message chat story world
        life city place price cost total level score point mode view zoom
        copy paste cut undo redo print share like follow rate review vote ask
        answer report back next first last less only here this that it me
        us we good best fast slow early late full empty safe private public
        today tonight later soon free paid sent saved done ready lost found
        win lose sleep wake rest move jump drop fix test build plan track
    }
}
proc gen::phraseText {} {
    variable common; variable testTexts
    set held [string tolower [join $testTexts]]
    set words {}
    foreach i [lrange {0 1 2} 0 [pick {1 1 2}]] {
        while 1 {
            set w [pick $common]
            if {[lsearch -exact $held $w] < 0 && [t2u::lexClass $w] eq "none"} break
        }
        lappend words $w
    }
    if {[chance 0.75]} {lset words 0 [string totitle [lindex $words 0]]}
    return $words
}

proc gen::madeText {} {
    set cons {b c d f g h j k l m n p r s t v w z br st tr pl}
    set vow {a e i o u}
    set words {}
    set n [pick {1 1 1 1 2 2 2 3}]
    for {set i 0} {$i < $n} {incr i} {
        set w ""
        set syl [pick {1 2 2 3}]
        for {set j 0} {$j < $syl} {incr j} {append w [pick $cons][pick $vow]}
        if {[chance 0.4]} {append w [pick {n r s t l}]}
        if {[t2u::kindOf $w] ne "" || [t2u::colorOf $w] ne "" || [t2u::sizeOf $w] ne ""} {set w ${w}x}
        set c [rand]
        if {$c < 0.55} {set w [string totitle $w]} elseif {$c < 0.65} {set w [string toupper $w]}
        if {[chance 0.05]} {append w [pick {! ? 2 1}]}
        lappend words $w
    }
    return $words
}

# A random widget spec and its gold widget.
proc gen::spec {second} {
    variable kindW; variable colorW; variable sizeW; variable weightW
    variable mode; variable trainTexts; variable testTexts
    set tl [expr {$mode eq "train" ? $trainTexts : $testTexts}]
    set bare [expr {[chance [expr {$second ? 0.4 : 0.1}]]}]
    set kind [expr {$bare ? "label" : [pick [dict keys $kindW]]}]
    if {!$bare && [chance 0.3]} {set kind button}
    set kw [expr {$bare ? "" : [pool [dict get $kindW $kind]]}]
    set textW [expr {($bare || [chance 0.9]) ? [pick $tl] : ""}]
    if {$textW ne "" && $mode eq "train"} {
        set c [rand]
        if {$c < 0.35} {set textW [madeText]} elseif {$c < 0.6} {set textW [phraseText]}
    }
    set cw [expr {[chance [expr {$second ? 0.3 : 0.55}]] ? [pool $colorW] : ""}]
    set sw [expr {(!$bare || $mode eq "train") && [chance [expr {$bare ? 0.15 : 0.2}]] ? [pool $sizeW] : ""}]
    set bw [expr {!$bare && [chance 0.15] ? [pool $weightW] : ""}]
    set quote [chance 0.25]
    set og {}; set opre {}; set opost {}
    variable noBackground [expr {$cw ne ""}]
    if {!$bare} {lassign [options $kind $kw] og opre opost kw}
    # A background option is the color slot.
    set gc [t2u::colorOf $cw]
    if {[dict exists $og background]} {
        set gc [dict get $og background]
        dict unset og background
    }
    set gold [t2u::widget kind $kind text [join $textW] color $gc \
        size [expr {$sw eq "" ? "normal" : [t2u::sizeOf $sw]}] \
        weight [expr {$bw eq "" ? "normal" : "bold"}] opts $og]
    list [dict create kindW $kw textW $textW colorW $cw sizeW $sw weightW $bw quote $quote \
        optPre $opre optPost $opost] $gold
}

# One typo in a word of 4 letters or more that is not a text.
proc gen::typo {toks {only ""}} {
    set idx {}
    set i 0
    foreach t $toks {
        if {$only ne "" && ![string match $only* [lindex $t 1]]} {incr i; continue}
        if {[string length [lindex $t 0]] >= 4 && ![string match {[TX]*} [lindex $t 1]]} {lappend idx $i}
        incr i
    }
    if {![llength $idx]} {return $toks}
    set i [pick $idx]
    set w [lindex $toks $i 0]
    set n [string length $w]
    set p [expr {1 + int([rand] * ($n - 1))}]
    switch [pick {del ins swap sub}] {
        del {set w [string replace $w $p $p]}
        ins {set w [string range $w 0 $p-1][pick {a e i o r s t n}][string range $w $p end]}
        swap {if {$p < $n - 1} {set w [string range $w 0 $p-1][string index $w $p+1][string index $w $p][string range $w $p+2 end]}}
        sub {set w [string replace $w $p $p [pick {a e i o r s t n l}]]}
    }
    lset toks $i 0 $w
    return $toks
}

proc gen::reltag {rel} {dict get {below RB above RA left RL right RR} $rel}

# One example: {tokens tags rel program starts}. The tags are the
# slots with the number of the widget (K1, T2, ...), or a relation tag. mode is train or test.
proc gen::example {m} {
    variable mode $m; variable usedHeld 0
    variable frames; variable tails; variable relTail; variable relBetween
    while 1 {
        set usedHeld 0
        lassign [spec 0] s1 g1
        set g2 ""
        set rel none
        if {[chance 0.6]} {
            lassign [spec 1] s2 g2
            set rel [pick {below below below above left right}]
            if {[dict get $s2 kindW] ne "" && [chance 0.35] && [dict exists $relBetween $rel]} {
                # W1 R W2
                set body [widgetPhrase 1 $s1]
                foreach w [pool [dict get $relBetween $rel]] {lappend body [list $w [reltag $rel]]}
                lappend body {*}[widgetPhrase 2 $s2]
            } elseif {$rel eq "below" && $m eq "train" && [chance 0.2]} {
                # "a button with small text Exit": the second widget with no
                # word of a place goes below.
                set body [widgetPhrase 1 $s1]
                lappend body {*}[lmap w [t2u::tokens [pick {with and , plus {and also}}]] {list $w O}]
                lappend body {*}[widgetPhrase 2 $s2]
            } else {
                set body [widgetPhrase 1 $s1]
                set tail [pool $tails]
                set rp [pool [dict get $relTail $rel]]
                foreach t [t2u::tokens $tail] {
                    switch -- $t {
                        W {lappend body {*}[widgetPhrase 2 $s2]}
                        R {foreach w [t2u::tokens $rp] {lappend body [list $w [reltag $rel]]}}
                        default {lappend body [list $t O]}
                    }
                }
            }
        } else {
            set body [widgetPhrase 1 $s1]
        }
        set frame [pool $frames]
        variable openers; variable enders
        # Train mode only, so the held-out and fuzz sets stay the same.
        if {$m eq "train" && [chance 0.1]} {set frame "[pool $openers] $frame"}
        if {$m eq "train" && [chance 0.25]} {set frame "$frame [pool $enders]"}
        set toks {}
        foreach t [t2u::tokens $frame] {
            if {$t eq "X"} {lappend toks {*}$body} else {lappend toks [list $t O]}
        }
        if {[chance 0.15]} {set toks [typo $toks]}
        if {[chance 0.1]} {set toks [typo $toks]}
        if {$m eq "train" && [chance 0.1]} {set toks [typo $toks]}
        # Two edits in one kind word: "buttnsn", "optiorn".
        if {$m eq "train" && [chance 0.08]} {set toks [typo [typo $toks K] K]}
        if {$m eq "test" && !$usedHeld} continue
        # The request with no option words, as the strip gives it: the
        # model reads it. A start mark on an option word goes to the next
        # word.
        set full $toks
        set kept {}
        set mark 0
        foreach t $toks {
            if {[lindex $t 1] eq "X"} {if {[lindex $t 2] eq "1"} {set mark 1}; continue}
            if {$mark} {set t [list {*}[lrange $t 0 1] 1]; set mark 0}
            lappend kept $t
        }
        if {[lindex [t2u::opts::strip [lmap t $full {lindex $t 0}]] 0] ne [lmap t $kept {lindex $t 0}]} {
            variable misses; incr misses
            variable missLog; if {[llength $missLog] < 15} {lappend missLog [list [lmap t $full {lindex $t 0}] [lmap t $kept {lindex $t 0}]]}
            continue
        }
        set toks $kept
        break
    }
    set words [lmap t $toks {lindex $t 0}]
    set tags [lmap t $toks {lindex $t 1}]
    set starts [lmap t $toks {expr {[lindex $t 2] eq "1"}}]
    list $words $tags $rel [t2u::canon $g1 $g2 $rel] $starts $full
}

# The text of a request from its tokens.
proc gen::text {words} {
    set s [join $words " "]
    regsub -all { ([.,;:])} $s {\1} s
    regsub -all {" ([^"]*) "} $s {"\1"} s
    return $s
}

# The fuzzer: a request of the held-out pieces and texts, then changes
# that keep its program: a frame that no pool has, a lower or upper
# first letter, and up to three typos.
namespace eval gen {
    variable fuzzFrames {
        {yo , i want X} {hey can i have X} {X , thanks} {could i get X}
        {X ok} {just X} {quick: X} {so , X} {X , if possible}
        {i would like X} {okay make X now} {X for my app}
    }
}
proc gen::fuzz {} {
    variable fuzzFrames
    lassign [example test] words tags rel prog starts toks
    if {[chance 0.4]} {
        # Drop the frame words before the first slot or article, and
        # put the body in a new frame.
        set i 0
        while {$i < [llength $toks] && [lindex $toks $i 1] eq "O" &&
               [string tolower [lindex $toks $i 0]] ni {a an the one}} {incr i}
        set body [lrange $toks $i end]
        set out {}
        foreach f [t2u::tokens [pick $fuzzFrames]] {
            if {$f eq "X"} {lappend out {*}$body} else {lappend out [list $f O 0]}
        }
        set toks $out
    }
    foreach k {1 2 3} {if {[chance 0.2]} {set toks [typo $toks]}}
    set first [lindex $toks 0 0]
    if {[lindex $toks 0 1] eq "O"} {
        lset toks 0 0 [expr {[chance 0.5] ? [string totitle $first] : [string tolower $first]}]
    }
    set words [lmap t $toks {lindex $t 0}]
    list [text $words] [t2u::progString $prog]
}
