# SPDX-License-Identifier: MIT
#
# The model of the search by meaning, with no access to the host. The
# build trains it on the text of the site and of the code that the site
# documents, and writes meaning.json beside search.json. The panel of the
# search field reads it with web/meaning.tcl.
#
# The words. `tokens` splits a text into tokens:
#
# - a Tcl name stays whole: "lsort", "ttk::combobox", and a command of
#   two words of the index, such as "string map" or "wm title";
# - an English word goes to its stem with the rules of web/find.tcl, so
#   "sorting" and "sorts" are "sort";
# - the common English words ("the", "to", "with") go out.
#
# The training. The model is the skip-gram model with negative sampling
# (word2vec): each token has a word vector W and a context vector C, and
# the model makes W(a)·C(b) large for two tokens near each other and
# small for a random pair. `train` counts each pair of tokens at a
# distance of at most `window` in a chunk (a paragraph, an item, a
# heading, or a block of code), with the weight (window - d + 1) / window
# of word2vec. It then maximizes the expected objective of the sampling
# over the whole corpus with full-batch steps:
#
#   S = W·Cᵀ
#   L = sum X ⊙ log σ(S) + N ⊙ log σ(-S)
#   ∂L/∂S = X - (X + N) ⊙ σ(S)
#
# X is the matrix of the pair counts, and N = k·r·pᵀ the expected count
# of the negative samples: r is the count of pairs of each token, p the
# unigram distribution to the power 0.75, and k the count of negative
# samples of each pair. The gradients of W and C are (∂L/∂S)·C and
# (∂L/∂S)ᵀ·W, and Adam does each step. The commands of ztcl::tensor
# compute each step in a fixed order, and the start values come from
# randn with a fixed seed, so two builds give the same bits. The vector
# of a token is W + C, at the length 1.
#
# The entries. `model` learns a vector for each page entry of
# search.json (a command, a subcommand, or a guide page) from the
# sentences of its page; the comment of `model` has the steps.
#
# The file. The score of a token for an entry is the product of the
# token vector and the entry vector. The file keeps the `top` best
# entries of each token, with their scores as bytes (255 is the best
# score of the model). The score of a query is the mean of the scores of
# its tokens, so it ranks the entries as the product of the mean of the
# token vectors does; an entry that is not in the list of a token counts
# 0 for that token.
#
#   v       2, the format
#   weight  the weight of the score by meaning in the ranking
#   top     the count of entries of each token
#   words   the tokens
#   idf     the idf of each token, times 10, as integers
#   near    the entry numbers of each token, `top` for each token, as
#           16-bit integers (little-endian) in base64
#   sims    the score of each of them, as bytes in base64

namespace eval fm::meaning {
    # The English words that are not tokens.
    variable stop {}
    foreach w {a about after again all also an and any are as at be been
        before being both but by can could did do does doing done down
        each else few for from had has have having he her here hers him
        his how i if in into is it its itself just let may me more most
        must my no nor not now of off on once one only or other our ours
        out over own same she should so some such than that the their
        theirs them then there these they this those through to too two
        under until up us very was way we were what when where which
        while who whom why will with would you your yours} {
        dict set stop $w 1
    }
    # The stem of each word that `tokens` saw.
    variable stems {}
    # The options of the model, and their defaults.
    variable defaults {dims 64 window 5 minc 3 maxv 4096 neg 5 steps 60 rate 0.05 seed 1 weight 0 top 32 sentences 40 sharp 10 batch 1024 epochs 4 srate 0.003}
}

# The stem of a word. web/find.tcl has the same rules.
proc fm::meaning::stem {w} {
    set n [string length $w]
    if {$n <= 3} { return $w }
    if {[regexp {^(.+[^aeiou])ies$} $w -> b]} { return ${b}y }
    if {$n > 5 && [regexp {^(.+?)(ing|ed)$} $w -> b]} {
        if {[regexp {^(.*)([bdgklmnprt])\2$} $b -> c d]} { return $c$d }
        return $b
    }
    if {[regexp {^(.+(?:ss|sh|ch|x|z))es$} $w -> b]} { return $b }
    if {[regexp {^(.+[^su])s$} $w -> b]} { return $b }
    return $w
}

# The names of an index: a dict of each name of a command, a subcommand,
# or an option (each word of it), and a dict of the commands of two
# words: the first word and the list of the second words.
proc fm::meaning::names {index} {
    set kinds [dict get $index kinds]
    set names {}
    set phrases {}
    foreach e [dict get $index entries] {
        set kind [lindex $kinds [lindex $e 0]]
        if {$kind ni {command subcommand option}} { continue }
        set t [string tolower [string trim [lindex $e 3]]]
        set ws [regexp -all -inline {[a-z_][a-z0-9_]*(?:::[a-z0-9_]+)*} $t]
        if {$kind eq "option"} { set ws [lrange $ws 0 end-1] }
        foreach w $ws { dict set names $w 1 }
        if {$kind ne "option" && [llength $ws] == 2} {
            lassign $ws a b
            if {![dict exists $phrases $a] || $b ni [dict get $phrases $a]} { dict lappend phrases $a $b }
        }
    }
    list $names $phrases
}

# The tokens of TEXT. NAMES and PHRASES come from `names`.
proc fm::meaning::tokens {text names phrases} {
    variable stop
    variable stems
    set ws [regexp -all -inline {[a-z_][a-z0-9_]*(?:::[a-z0-9_]+)*} [string tolower $text]]
    set out {}
    set n [llength $ws]
    for {set i 0} {$i < $n} {incr i} {
        set w [lindex $ws $i]
        if {[dict exists $phrases $w] && $i + 1 < $n} {
            set next [lindex $ws $i+1]
            if {$next in [dict get $phrases $w]} {
                lappend out "$w $next"
                incr i
                continue
            }
        }
        if {[string length $w] < 2 || [dict exists $stop $w]} { continue }
        if {[dict exists $names $w] || [string first :: $w] >= 0} {
            lappend out $w
        } elseif {[dict exists $stems $w]} {
            lappend out [dict get $stems $w]
        } else {
            set st [stem $w]
            dict set stems $w $st
            lappend out $st
        }
    }
    return $out
}

# The chunks of the HTML of a page: the text of each paragraph, item,
# heading, cell, and code block.
proc fm::meaning::htmlchunks {html} {
    regsub -all {</(?:p|li|h[1-6]|pre|td|th|dd|dt|blockquote|div|section|summary)>|<br\s*/?>} $html "\x01" t
    regsub -all {<[^>]*>} $t " " t
    set t [string map {&lt; < &gt; > &quot; \" &#39; ' &amp; &} $t]
    split $t \x01
}

# The chunks of a plain text, such as a source file or Markdown: the
# blocks between empty lines.
proc fm::meaning::textchunks {text} {
    regsub -all {\n[ \t]*\n} $text "\x01" t
    split $t \x01
}

# Trains the model on CHUNKS, a list of lists of tokens. Gives a dict:
# words (the tokens of the model), vec (a tensor f32 {V dims} of their
# vectors at the length 1), idf (the idf of each token), and stats.
proc fm::meaning::train {chunks opts} {
    package require ztcl::tensor
    set o [dict merge $::fm::meaning::defaults $opts]
    dict with o {}
    set T ::ztcl::tensor
    # The vocabulary: the tokens with minc uses or more, the most used
    # first, at most maxv.
    set freq {}
    set df {}
    foreach c $chunks {
        set seen {}
        foreach t $c {
            dict incr freq $t
            if {![dict exists $seen $t]} { dict set seen $t 1; dict incr df $t }
        }
    }
    set cand {}
    dict for {t n} $freq { if {$n >= $minc} { lappend cand [list $t $n] } }
    set cand [lrange [lsort -integer -decreasing -index 1 [lsort -index 0 $cand]] 0 $maxv-1]
    set words [lmap x $cand { lindex $x 0 }]
    set V [llength $words]
    set id {}
    set i 0
    foreach w $words { dict set id $w $i; incr i }
    # The pair counts.
    set pairs {}
    set ntok 0
    foreach c $chunks {
        set ids {}
        foreach t $c { if {[dict exists $id $t]} { lappend ids [dict get $id $t] } }
        set n [llength $ids]
        incr ntok $n
        for {set i 0} {$i < $n} {incr i} {
            set a [lindex $ids $i]
            set end [expr {min($n - 1, $i + $window)}]
            for {set j [expr {$i + 1}]} {$j <= $end} {incr j} {
                dict incr pairs [expr {$a * $V + [lindex $ids $j]}] [expr {$window - $j + $i + 1}]
            }
        }
    }
    set rows {}
    dict for {k w} $pairs {
        set a [expr {$k / $V}]
        set b [expr {$k % $V}]
        dict lappend rows $a $b $w
        dict lappend rows $b $a $w
    }
    set bytes ""
    set zero [lrepeat $V 0.0]
    set rsum {}
    for {set r 0} {$r < $V} {incr r} {
        set l $zero
        set s 0.0
        if {[dict exists $rows $r]} {
            foreach {b w} [dict get $rows $r] {
                set x [expr {double($w) / $window}]
                lset l $b [expr {[lindex $l $b] + $x}]
                set s [expr {$s + $x}]
            }
        }
        lappend rsum $s
        append bytes [binary format f* $l]
    }
    unset rows pairs
    set X [$T raw f32 [list $V $V] $bytes]
    unset bytes
    # The negative samples: k·r·pᵀ.
    set p [lmap x $cand { expr {pow([lindex $x 1], 0.75)} }]
    set ps [tcl::mathop::+ {*}$p]
    set P [$T of [lmap x $p { expr {$x / $ps} }] -shape [list 1 $V]]
    set R [$T of [lmap x $rsum { expr {$x * $neg} }] -shape [list $V 1]]
    set A [$T add $X [$T matmul $R $P]]
    # Adam on W and C.
    set W [$T randn [list $V $dims] -seed $seed -std [expr {0.5 / $dims}]]
    set C [$T randn [list $V $dims] -seed [expr {$seed + 1}] -std [expr {0.5 / $dims}]]
    set mW [$T zeros [list $V $dims]]; set vW $mW; set mC $mW; set vC $mW
    set b1 0.9; set b2 0.999
    for {set s 1} {$s <= $steps} {incr s} {
        set S [$T linear $W $C]
        set G [$T sub $X [$T mul $A [$T sigmoid $S]]]
        set gW [$T matmul $G $C]
        set gC [$T matmul [$T transpose $G] $W]
        unset S G
        set c1 [expr {$rate / (1.0 - pow($b1, $s))}]
        set c2 [expr {1.0 / (1.0 - pow($b2, $s))}]
        foreach {P_ g m v} {W gW mW vW C gC mC vC} {
            set $m [$T axpby $b1 [set $m] [expr {1 - $b1}] [set $g]]
            set $v [$T axpby $b2 [set $v] [expr {1 - $b2}] [$T square [set $g]]]
            set step [$T div [$T mul [set $m] $c1] [$T add [$T sqrt [$T mul [set $v] $c2]] 1e-8]]
            set $P_ [$T add [set $P_] $step]
        }
    }
    set E [unit [$T add $W $C]]
    set nch [llength $chunks]
    set idf [lmap w $words { expr {log(double($nch) / [dict get $df $w])} }]
    return [dict create words $words vec $E idf $idf stats [dict create tokens $ntok vocab $V chunks $nch]]
}

# The rows of the tensor M at the length 1.
proc fm::meaning::unit {M} {
    set T ::ztcl::tensor
    set n [$T sqrt [$T add [$T sum [$T square $M] -axis 1 -keepdims] 1e-12]]
    $T div $M $n
}

# The weighted mean of the vectors of TOKENS: each token with tf·idf.
# Gives a tensor {1 dims}, or "" for no known token.
proc fm::meaning::mean {model ids tokens} {
    set T ::ztcl::tensor
    set tf {}
    foreach t $tokens {
        if {[dict exists $ids $t]} { dict incr tf [dict get $ids $t] }
    }
    if {![dict size $tf]} { return "" }
    set idf [dict get $model idf]
    set rows [dict keys $tf]
    set wts [lmap r $rows { expr {[dict get $tf $r] * [lindex $idf $r]} }]
    set v [$T matmul [$T of $wts -shape [list 1 [llength $rows]]] [$T gather [dict get $model vec] $rows]]
    unit $v
}

# The code of the model, for the key of the cache: the procs and the
# options of this file.
proc fm::meaning::code {} {
    variable stop
    variable defaults
    set out [list $stop $defaults]
    foreach p [lsort [info procs ::fm::meaning::*]] {
        lappend out $p [info args $p] [info body $p]
    }
    return $out
}

# A script that defines the procs and the variables of this file in a
# new interpreter or thread. They cannot read the files of the program
# (//zipfs:/app).
proc fm::meaning::script {} {
    variable stop
    variable defaults
    set out [list namespace eval ::fm::meaning [list variable stems {} stop $stop defaults $defaults]]
    foreach p [info procs ::fm::meaning::*] {
        set params [lmap a [info args $p] { expr {[info default $p $a v] ? [list $a $v] : $a} }]
        append out \n [list proc $p $params [info body $p]]
    }
    return $out
}

# Builds meaning.json in a new interpreter. INDEX is the text of
# search.json, and the other arguments are those of `build`. In ztcl
# 1.0.0-beta.10, `package require ztcl::json` makes each later `expr`
# of the interpreter about 50 times slower. So this interpreter parses
# the index, and the new interpreter, with no ztcl::json, trains.
proc fm::meaning::isolated {index docs pages opts} {
    variable stop
    variable defaults
    package require ztcl::json
    set d [ztcl::json parse $index]
    if {[catch {interp create} i]} { return [build $d $docs $pages $opts] }
    try {
        $i eval [script]
        return [$i eval [list fm::meaning::build $d $docs $pages $opts]]
    } finally {
        interp delete $i
    }
}

# Builds meaning.json. D is the parsed search.json. DOCS is a list of
# the kind (html or text) and the text of each document of the
# corpus. PAGES is a dict of each page path and its HTML. OPTS has the
# keys of `defaults`. Gives the text of meaning.json and a dict of the
# counts.
proc fm::meaning::build {d docs pages opts} {
    set o [dict merge $::fm::meaning::defaults $opts]
    set chunks [corpus $d $docs]
    # A site with too little text has a model with no token.
    set n 0
    foreach c $chunks { incr n [llength $c] }
    if {$n < 200} {
        return [list "{\"v\":2,\"weight\":[dict get $o weight],\"top\":0,\"words\":\[\],\"idf\":\[\],\"near\":\"\",\"sims\":\"\"}\n" [dict create tokens $n vocab 0]]
    }
    set model [train $chunks $o]
    model $d $model $pages $o
}

# The chunks of the corpus: a list of lists of tokens. D is the parsed
# index, and DOCS the list of `build`.
proc fm::meaning::corpus {d docs} {
    lassign [names $d] names phrases
    set chunks {}
    foreach {kind text} $docs {
        foreach c [expr {$kind eq "html" ? [htmlchunks $text] : [textchunks $text]}] {
            set ts [tokens $c $names $phrases]
            if {[llength $ts] > 1} { lappend chunks $ts }
        }
    }
    return $chunks
}

# The tokens of TOKENS with a vector, as a list of the token number and
# its weight: tf·idf, with a sum of 1. Gives "" for no known token.
proc fm::meaning::sparse {model ids tokens} {
    set tf {}
    foreach t $tokens {
        if {[dict exists $ids $t]} { dict incr tf [dict get $ids $t] }
    }
    if {![dict size $tf]} { return "" }
    set idf [dict get $model idf]
    set out {}
    set sum 0.0
    dict for {r n} $tf {
        set w [expr {$n * max(0.1, [lindex $idf $r])}]
        lappend out $r $w
        set sum [expr {$sum + $w}]
    }
    set i 1
    foreach {r w} $out { lset out $i [expr {$w / $sum}]; incr i 2 }
    return $out
}

# A tensor {count V} with a row for each list of LISTS of `sparse`.
proc fm::meaning::dense {lists V} {
    set zero [binary format f$V [lrepeat $V 0.0]]
    set bytes ""
    foreach l $lists {
        set row $zero
        foreach {r w} $l {
            set at [expr {4 * $r}]
            set row [string replace $row $at [expr {$at + 3}] [binary format f $w]]
        }
        append bytes $row
    }
    ::ztcl::tensor raw f32 [list [llength $lists] $V] $bytes
}

# The sentences of the HTML of a page: the text of each chunk, split
# after each ".", "!", and "?" before a space.
proc fm::meaning::sentences {html} {
    set out {}
    foreach c [htmlchunks $html] {
        regsub -all {([.!?])\s+} $c "\\1\x02" c
        lappend out {*}[split $c \x02]
    }
    return $out
}

# The text of meaning.json and the counts, from the parsed index D and
# the MODEL of `train`.
#
# The entries of the model are the page entries of the index: a command,
# a subcommand, and a guide page. The model learns a vector U for each
# one and a square matrix M, so that a query q (the tf·idf mean of its
# token vectors) gives the right entry the best score q·M·Uᵀ. The
# examples are the sentences of each page: each sentence is a query for
# the entry of its page, and the title and the description of the page
# are one more. The loss is the cross-entropy of the softmax of the
# scores over all entries, at the scale `sharp`, with Adam on U and M,
# in batches of `batch` sentences in the order of `perm` with the seed.
# Each tenth sentence of a page is held out, and the counts give the
# part of them with the right entry first.
proc fm::meaning::model {d model pages o} {
    set T ::ztcl::tensor
    lassign [names $d] names phrases
    set ids {}
    set i 0
    foreach w [dict get $model words] { dict set ids $w $i; incr i }
    set kinds [dict get $d kinds]
    set desc {}
    foreach p [dict get $d pages] { dict set desc [lindex $p 0] "[lindex $p 1]. [lindex $p 2]" }
    # The entries, their start vectors, and the examples.
    set rows {}
    set nums {}
    set seen {}
    set train {}
    set hold {}
    set n -1
    foreach e [dict get $d entries] {
        incr n
        lassign $e k path anchor title line
        set kind [lindex $kinds $k]
        if {$anchor ne "" || $kind eq "heading" || [dict exists $seen $path] || ![dict exists $pages $path]} { continue }
        set head [expr {[dict exists $desc $path] ? [dict get $desc $path] : $title}]
        set ht [concat [tokens $title $names $phrases] [tokens $head $names $phrases] [tokens $line $names $phrases]]
        set v [mean $model $ids $ht]
        if {$v eq ""} { continue }
        dict set seen $path 1
        set c [llength $rows]
        lappend rows $v
        lappend nums $n
        lappend train [list $c [sparse $model $ids $ht]]
        set j 0
        foreach sent [sentences [dict get $pages $path]] {
            set ts [tokens $sent $names $phrases]
            if {[llength $ts] < 2} { continue }
            set q [sparse $model $ids $ts]
            if {$q eq ""} { continue }
            if {$j % 10 == 9} { lappend hold [list $c $q] } else { lappend train [list $c $q] }
            if {[incr j] >= [dict get $o sentences]} { break }
        }
    }
    set N [llength $rows]
    set dims [dict get $o dims]
    set U [$T concat {*}$rows]
    set M [$T cast [$T onehot [$T flat [$T arange $dims i32]] $dims] f32]
    set sharp [dict get $o sharp]
    set V [llength [dict get $model words]]
    set E [dict get $model vec]
    set X [lmap x $train { lindex $x 1 }]
    set Y [lmap x $train { lindex $x 0 }]
    set ns [llength $Y]
    set B [dict get $o batch]
    set mU [$T zeros [list $N $dims]]; set vU $mU
    set mM [$T zeros [list $dims $dims]]; set vM $mM
    set mE [$T zeros [list $V $dims]]; set vE $mE
    set rate [dict get $o srate]
    set step 0
    for {set ep 0} {$ep < [dict get $o epochs]} {incr ep} {
        set order [$T flat [$T perm $ns [expr {[dict get $o seed] + $ep}]]]
        for {set at 0} {$at < $ns} {incr at $B} {
            set idx [lrange $order $at [expr {$at + $B - 1}]]
            set Xb [dense [lmap i $idx { lindex $X $i }] $V]
            set q [$T matmul $Xb $E]
            set Q [$T matmul $q $M]
            set y [lmap i $idx { lindex $Y $i }]
            set P [$T softmax [$T mul [$T linear $Q $U] $sharp]]
            set G [$T mul [$T sub $P [$T onehot $y $N f32]] [expr {double($sharp) / [llength $idx]}]]
            set GU [$T matmul $G $U]
            set gU [$T matmul [$T transpose $G] $Q]
            set gM [$T matmul [$T transpose $q] $GU]
            set gE [$T matmul [$T transpose $Xb] [$T linear $GU $M]]
            incr step
            set c1 [expr {$rate / (1.0 - pow(0.9, $step))}]
            set c2 [expr {1.0 / (1.0 - pow(0.999, $step))}]
            foreach {P_ g m v} {U gU mU vU M gM mM vM E gE mE vE} {
                set $m [$T axpby 0.9 [set $m] 0.1 [set $g]]
                set $v [$T axpby 0.999 [set $v] 0.001 [$T square [set $g]]]
                set $P_ [$T sub [set $P_] [$T div [$T mul [set $m] $c1] [$T add [$T sqrt [$T mul [set $v] $c2]] 1e-8]]]
            }
        }
    }
    # The part of the held-out sentences with the right entry first.
    set right 0
    if {[llength $hold]} {
        set H [$T matmul [$T matmul [dense [lmap x $hold { lindex $x 1 }] $V] $E] $M]
        foreach got [$T flat [$T argmax [$T linear $H $U] -axis 1]] x $hold {
            if {$got == [lindex $x 0]} { incr right }
        }
    }
    # The score of each token for each entry, and the best entries of
    # each token.
    set S [$T linear [$T matmul $E $M] $U]
    set top [expr {min([dict get $o top], $N)}]
    set high [$T item [$T max $S]]
    set near {}
    set sims {}
    for {set r 0} {$r < $V} {incr r} {
        set row [$T slice $S $r]
        set best [$T flat [$T slice [$T argsort $row -decreasing] [list 0 [expr {$top - 1}]]]]
        foreach i $best c [$T flat [$T gather $row $best]] {
            lappend near [lindex $nums $i]
            lappend sims [expr {$c > 0 ? round(255 * $c / $high) : 0}]
        }
    }
    set words [lmap w [dict get $model words] { string cat \" [string map {\\ \\\\ \" \\\"} $w] \" }]
    set idf [lmap x [dict get $model idf] { expr {round(10 * $x)} }]
    set json "{\"v\":2,\"weight\":[dict get $o weight],\"top\":$top,\n\"words\":\[[join $words ,]\],\n\"idf\":\[[join $idf ,]\],\n\"near\":\"[binary encode base64 [binary format s* $near]]\",\n\"sims\":\"[binary encode base64 [binary format c* $sims]]\"}\n"
    set stats [dict get $model stats]
    dict set stats entries $N
    dict set stats examples $ns
    dict set stats held [llength $hold]
    dict set stats heldtop1 [expr {[llength $hold] ? round(100.0 * $right / [llength $hold]) : 0}]
    dict set stats bytes [string length $json]
    list $json $stats
}
