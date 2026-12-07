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
# The file (format 3). The score of a query for an entry is the product
# q·P of the query vector q and the vector P of the entry. The query
# vector is the sum of the token vectors T of its tokens, each times its
# idf weight, over the sum of the weights. T is the trained token vector
# times the square matrix of `model`, so the browser needs no matrix. Each
# row of T and of P is 8-bit: a byte b from 1 to 255 and a scale s for
# the row, with the value (b − 128)·s.
#
#   v          3, the format
#   weight     the weight of the list by meaning in the ranking
#   dims       the count of numbers of each vector
#   words      the tokens
#   idf        the idf of each token, times 10, as integers
#   tok        the rows of T, as bytes in base64
#   tokscale   the scale of each row of T, as 32-bit floats
#              (little-endian) in base64
#   entries    the entry number of the index of each row of P, as 16-bit
#              integers (little-endian) in base64; 65535 is no entry
#   page       the rows of P, as bytes in base64
#   pagescale  the scale of each row of P
#
# Format 2 (`near` and `sims`, the best entries of each token) is still
# read by web/meaning.tcl.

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
    # The subword rows of each word that `grams` saw.
    variable gramsof {}
    # The options of the model, and their defaults.
    variable defaults {dims 64 window 5 minc 3 maxv 4096 neg 5 steps 60 rate 0.05 seed 1 weight 0 top 32 sentences 40 synonyms {} pairmax 60 reuse 10 limit 300 tune 1 enc 0 grams 2048 beta 0.3 typos 3 sharp 10 batch 1024 epochs 4 srate 0.003 scale 0 patience 2}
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
    # The pair counts, as tensors. All ids go in one i32 tensor, with
    # window pads of the id V between the chunks, so that no pair crosses
    # a chunk. The key of the pair (a, b) is a·(V+1) + b, and each pair
    # comes in both orders. A sort of the keys and a running sum of the
    # weights give each distinct key and its weight.
    set B [expr {$V + 1}]
    set pad [binary format i* [lrepeat $window $V]]
    set bytes $pad
    set ntok 0
    foreach c $chunks {
        set ids {}
        foreach t $c { if {[dict exists $id $t]} { lappend ids [dict get $id $t] } }
        incr ntok [llength $ids]
        append bytes [binary format i* $ids] $pad
    }
    set all [$T raw i32 [list [expr {[string length $bytes] / 4}]] $bytes]
    unset bytes
    set keys {}
    set ws {}
    for {set d 1} {$d <= $window} {incr d} {
        set lo [$T slice $all [list 0 end-$d]]
        set hi [$T slice $all [list $d end]]
        lappend keys [$T add [$T mul $lo $B] $hi] [$T add [$T mul $hi $B] $lo]
        set n [$T size $lo]
        set w [$T full [list [expr {2 * $n}]] [expr {$window - $d + 1}] i32]
        lappend ws $w
    }
    unset all lo hi
    set keys [$T concat {*}$keys]
    set ws [$T concat {*}$ws]
    set o [$T argsort $keys]
    set keys [$T gather $keys $o]
    set ws [$T cumsum [$T gather $ws $o]]
    unset o
    set last [$T concat [$T where [$T sub [$T slice $keys {1 end}] [$T slice $keys {0 end-1}]]] \
        [$T of [expr {[$T size $keys] - 1}] -dtype i32 -shape 1]]
    set keys [$T gather $keys $last]
    set ws [$T gather $ws $last]
    set ws [$T sub $ws [$T concat [$T of 0 -dtype i32 -shape 1] [$T slice $ws {0 end-1}]]]
    unset last
    # The rows of X, from blocks of the distinct keys.
    set bytes ""
    set zero [lrepeat $V 0.0]
    set rsum {}
    set r 0
    set l $zero
    set s 0.0
    set n [$T size $keys]
    for {set i 0} {$i < $n} {incr i 65536} {
        set j [expr {min($n, $i + 65536) - 1}]
        foreach k [$T flat [$T rows $keys $i $j]] w [$T flat [$T rows $ws $i $j]] {
            set a [expr {$k / $B}]
            set b [expr {$k % $B}]
            if {$a >= $V} break
            while {$r < $a} {
                lappend rsum $s
                append bytes [binary format f* $l]
                set l $zero
                set s 0.0
                incr r
            }
            if {$b < $V} {
                set x [expr {double($w) / $window}]
                lset l $b $x
                set s [expr {$s + $x}]
            }
        }
    }
    while {$r < $V} {
        lappend rsum $s
        append bytes [binary format f* $l]
        set l $zero
        set s 0.0
        incr r
    }
    unset keys ws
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
        set G [$T sigmoid [$T linear $W $C]]
        set G [$T sub $X [$T mul $A $G]]
        set gW [$T matmul $G $C]
        # Gᵀ·W as (Wᵀ·G)ᵀ, with no transpose of the V×V matrix.
        set gC [$T transpose [$T matmul [$T transpose $W] $G]]
        unset G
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
proc fm::meaning::isolated {index docs pages opts {limit 0}} {
    package require ztcl::json
    set d [ztcl::json parse $index]
    apart [list fm::meaning::build $d $docs $pages $opts] $limit
}

# Runs the command CMD of this namespace in a new interpreter, with a
# time limit of LIMIT seconds (0: none) when the interpreter has one.
proc fm::meaning::apart {cmd {limit 0}} {
    if {[catch {interp create} i]} { return [{*}$cmd] }
    try {
        if {$limit > 0} {
            catch {interp limit $i time -seconds [expr {[clock seconds] + $limit}]}
        }
        $i eval [script]
        return [$i eval $cmd]
    } finally {
        interp delete $i
    }
}

# The rows of the matrix X {rows dims} at 8 bits: the bytes, a row after
# a row, and the scales as 32-bit floats (the top of the file).
proc fm::meaning::q8 {X} {
    set T ::ztcl::tensor
    set s [$T maximum [$T div [$T max [$T abs $X] -axis 1 -keepdims] 127.0] 1e-30]
    set q [$T div $X $s]
    set bytes [binary format c* [lmap x [$T flat $q] { expr {round($x) + 128} }]]
    list $bytes [binary format f* [$T flat $s]]
}

# The text of meaning.json of a model with no token.
proc fm::meaning::empty {weight} {
    return "{\"v\":2,\"weight\":$weight,\"top\":0,\"words\":\[\],\"idf\":\[\],\"near\":\"\",\"sims\":\"\"}\n"
}

# The text of meaning.json JSON of an earlier index for the index D: the
# entry of each number of PATHS (the path of each entry of the earlier
# index) goes to the entry of its page in D, and a page that is not in D
# has no entry. WEIGHT is the weight of the file.
proc fm::meaning::remap {json paths d weight} {
    set kinds [dict get $d kinds]
    set now {}
    set n 0
    foreach e [dict get $d entries] {
        lassign $e k path anchor
        if {$anchor eq "" && [lindex $kinds $k] ne "heading" && ![dict exists $now $path]} { dict set now $path $n }
        incr n
    }
    if {[regexp {"entries":"([^"]*)"} $json -> ents]} {
        binary scan [binary decode base64 $ents] su* ents
        set ents [lmap e $ents {
            set p [lindex $paths $e]
            expr {$e != 65535 && [dict exists $now $p] ? [dict get $now $p] : 65535}
        }]
        regsub {"entries":"[^"]*"} $json "\"entries\":\"[binary encode base64 [binary format s* $ents]]\"" json
        regsub {"weight":[^,]*,} $json "\"weight\":$weight," json
        return $json
    }
    if {![regexp {"near":"([^"]*)"} $json -> near] || ![regexp {"sims":"([^"]*)"} $json -> sims]} { return $json }
    binary scan [binary decode base64 $near] su* near
    binary scan [binary decode base64 $sims] cu* sims
    set i 0
    foreach e $near {
        set p [lindex $paths $e]
        if {[dict exists $now $p]} {
            lset near $i [dict get $now $p]
        } else {
            lset near $i 0
            lset sims $i 0
        }
        incr i
    }
    regsub {"near":"[^"]*"} $json "\"near\":\"[binary encode base64 [binary format s* $near]]\"" json
    regsub {"sims":"[^"]*"} $json "\"sims\":\"[binary encode base64 [binary format c* $sims]]\"" json
    regsub {"weight":[^,]*,} $json "\"weight\":$weight," json
    return $json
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
        return [list [empty [dict get $o weight]] [dict create tokens $n vocab 0]]
    }
    set model [train $chunks $o]
    model $d $model $pages $o $docs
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

# The lists LISTS of `sparse` as two flat lists of the same length: the
# token numbers and the weights. Each list is cut to its 32 tokens of
# most weight, and padded with the token 0 at the weight 0.
proc fm::meaning::pad {lists} {
    set L 32
    set ids {}
    set ws {}
    foreach l $lists {
        if {[llength $l] > 2 * $L} { set l [lrange [lsort -real -decreasing -stride 2 -index 1 $l] 0 [expr {2 * $L - 1}]] }
        set n 0
        foreach {r w} $l { lappend ids $r; lappend ws $w; incr n }
        for {} {$n < $L} {incr n} { lappend ids 0; lappend ws 0.0 }
    }
    list $ids $ws
}

# A tensor {count dims} with the sum of the rows of E, times their
# weights, for each list of LISTS of `sparse`, in blocks of 1024: a
# `gather` of the rows and a sum over an axis. With LISTS empty, IDS and
# WS of `pad` are the one block.
proc fm::meaning::pool {E lists {ids {}} {ws {}}} {
    set T ::ztcl::tensor
    set L 32
    set dims [lindex [$T shape $E] 1]
    if {![llength $lists]} {
        set G [$T mul [$T gather $E $ids] [$T of $ws -shape [list [llength $ws] 1]]]
        return [$T sum [$T reshape $G [list [expr {[llength $ids] / $L}] $L $dims]] -axis 1]
    }
    set out {}
    for {set at 0} {$at < [llength $lists]} {incr at 1024} {
        lassign [pad [lrange $lists $at [expr {$at + 1023}]]] ids ws
        lappend out [pool $E {} $ids $ws]
    }
    $T concat {*}$out
}

# The gradient of the rows of E from the gradient R {count dims} of the
# rows of `pool` with IDS and WS of `pad`: row t gets the sum of w·R[b]
# for each place of the token t in the list b. The places go in the
# order of their tokens; a running sum of the rows and the difference at
# the end of each token give the sums with no scatter, and a `gather`
# puts them at their rows, with a zero row for each other token.
proc fm::meaning::spread {R ids ws V} {
    set T ::ztcl::tensor
    set L 32
    set dims [lindex [$T shape $R] 1]
    set order [lsort -integer -indices $ids]
    set rows {}
    set wo {}
    set ends {}
    set uniq {}
    set prev -1
    set i 0
    foreach k $order {
        set t [lindex $ids $k]
        if {$t != $prev && $prev >= 0} { lappend ends [expr {$i - 1}]; lappend uniq $prev }
        set prev $t
        lappend rows [expr {$k / $L}]
        lappend wo [lindex $ws $k]
        incr i
    }
    lappend ends [expr {$i - 1}]
    lappend uniq $prev
    set C [$T mul [$T gather $R $rows] [$T of $wo -shape [list [llength $wo] 1]]]
    set S [$T transpose [$T cumsum [$T transpose $C]]]
    set at [$T gather $S $ends]
    set before [$T concat [$T zeros [list 1 $dims]] [$T rows $at 0 [expr {[llength $ends] - 2}]]]
    if {[llength $ends] == 1} { set before [$T zeros [list 1 $dims]] }
    set sums [$T concat [$T sub $at $before] [$T zeros [list 1 $dims]]]
    set map [lrepeat $V [llength $uniq]]
    set j 0
    foreach t $uniq { lset map $t $j; incr j }
    $T gather $sums $map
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

# The extra examples of the entries: a list of the page path and a text.
# They come from four places:
#
#   - an option of a command page: its title and line;
#   - a sentence of a page or of a Markdown file that names a command in
#     code (<code> or `...`): the sentence with no code, for each command;
#   - a comment in code (a <pre> block or a source file) and the next
#     lines of code: the comment, for each command of the code;
#   - the synonyms of the site file: a text and a path.
#
# A sentence or a comment with more than three commands gives no example.
proc fm::meaning::pairs {d docs o} {
    set kinds [dict get $d kinds]
    set cmds {}
    set out {}
    foreach e [dict get $d entries] {
        lassign $e k path anchor title line
        set kind [lindex $kinds $k]
        if {$kind in {command subcommand} && $anchor eq ""} {
            set t [string tolower [string trim $title]]
            if {![dict exists $cmds $t]} { dict set cmds $t $path }
        } elseif {$kind eq "option"} {
            lappend out $path "$title $line"
        }
    }
    foreach {kind text} $docs {
        if {$kind eq "html"} {
            regsub -all {</(?:p|li|h[1-6]|td|th|dd|dt|blockquote|summary)>} $text "\x01" t
            foreach c [split $t \x01] {
                if {[regexp {<pre[^>]*>(.*)} $c -> code]} {
                    regsub -all {<[^>]*>} $code "" code
                    lappend out {*}[commented [unhtml $code] $cmds]
                    continue
                }
                regsub -all {([.!?])\s+} $c "\\1\x02" c
                foreach sent [split $c \x02] {
                    set names [regexp -all -inline {<code[^>]*>.*?</code>} $sent]
                    if {![llength $names]} continue
                    regsub -all {<code[^>]*>.*?</code>} $sent " " plain
                    regsub -all {<[^>]*>} $plain " " plain
                    set names [lmap n $names { regsub -all {<[^>]*>} $n "" }]
                    lappend out {*}[mentioned [unhtml $plain] [lmap n $names { unhtml $n }] $cmds]
                }
            }
        } else {
            lappend out {*}[commented $text $cmds]
            foreach c [textchunks $text] {
                if {[string first ` $c] < 0} continue
                regsub -all {([.!?])\s+} $c "\\1\x02" c
                foreach sent [split $c \x02] {
                    set names [regexp -all -inline {`[^`\n]+`} $sent]
                    if {![llength $names]} continue
                    regsub -all {`[^`\n]+`} $sent " " plain
                    lappend out {*}[mentioned $plain [lmap n $names { string trim $n ` }] $cmds]
                }
            }
        }
    }
    # A synonym counts as five examples, and comes first, before the
    # limit of pairmax.
    set syn {}
    foreach {text path} [dict get $o synonyms] {
        lappend syn {*}[lrepeat 5 $path $text]
    }
    concat $syn $out
}

proc fm::meaning::unhtml {t} {
    string map {&lt; < &gt; > &quot; \" &#39; ' &amp; &} $t
}

# The command of the start of a code text: two words, then one word.
proc fm::meaning::cmdof {code cmds} {
    set ws [regexp -all -inline {[A-Za-z_:][A-Za-z0-9_:]*} [string tolower $code]]
    if {[llength $ws] >= 2 && [dict exists $cmds "[lindex $ws 0] [lindex $ws 1]"]} {
        return [dict get $cmds "[lindex $ws 0] [lindex $ws 1]"]
    }
    if {[llength $ws] && [dict exists $cmds [lindex $ws 0]]} { return [dict get $cmds [lindex $ws 0]] }
    return ""
}

proc fm::meaning::mentioned {plain names cmds} {
    set paths {}
    foreach n $names {
        set p [cmdof $n $cmds]
        if {$p ne "" && $p ni $paths} { lappend paths $p }
    }
    if {[llength $paths] == 0 || [llength $paths] > 3} { return {} }
    set out {}
    foreach p $paths { lappend out $p $plain }
    return $out
}

# The examples of the comments of a code text: each run of comment lines
# and the next three lines of code.
proc fm::meaning::commented {code cmds} {
    set out {}
    set note ""
    set left 0
    set paths {}
    foreach l [concat [split $code \n] [list "#"]] {
        set l [string trim $l]
        if {[string index $l 0] eq "#"} {
            if {$left < 3} {
                if {[llength $paths] && [llength $paths] <= 3} {
                    foreach p $paths { lappend out $p $note }
                }
                set note ""
                set paths {}
            }
            append note " " [string trim [string trimleft $l #]]
            set left 3
        } elseif {$l ne "" && $left > 0} {
            incr left -1
            foreach part [concat [list $l] [lrange [split $l \[] 1 end]] {
                set p [cmdof $part $cmds]
                if {$p ne "" && $p ni $paths} { lappend paths $p }
            }
        }
    }
    return $out
}

# The hash FNV-1a of 32 bits of the text S. web/meaning.tcl has the same
# proc.
proc fm::meaning::fnv {s} {
    set h 2166136261
    foreach c [split $s ""] {
        set h [expr {(($h ^ [scan $c %c]) * 16777619) & 0xFFFFFFFF}]
    }
    return $h
}

# The subword rows of the word W: the hash of each group of three letters
# of "<W>", modulo H, after the V rows of the tokens. web/meaning.tcl has
# the same proc.
proc fm::meaning::grams {w V H} {
    variable gramsof
    if {[dict exists $gramsof $w]} { return [dict get $gramsof $w] }
    set t "<$w>"
    set out {}
    for {set i 0} {$i + 3 <= [string length $t]} {incr i} {
        set r [expr {$V + [fnv [string range $t $i $i+2]] % $H}]
        if {$r ni $out} { lappend out $r }
    }
    dict set gramsof $w $out
    return $out
}

# The features of a text for the encoder: the list of `sparse` for its
# TOKENS, times 1 − beta, and the subword rows of each word of TEXT that
# is not a common English word, with the weight beta shared among the
# words and their rows. With enc 0, the list of `sparse`.
proc fm::meaning::feats {model ids tokens text o} {
    variable stop
    set sp [sparse $model $ids $tokens]
    if {![dict get $o enc]} { return $sp }
    set V [llength [dict get $model words]]
    set H [dict get $o grams]
    set beta [dict get $o beta]
    set words {}
    foreach w [regexp -all -inline {[a-z_][a-z0-9_]*} [string tolower $text]] {
        if {[string length $w] >= 3 && ![dict exists $stop $w] && $w ni $words} { lappend words $w }
    }
    if {![llength $words]} { return $sp }
    if {$sp eq ""} { set beta 1.0 }
    set out {}
    foreach {r w} $sp { lappend out $r [expr {$w * (1.0 - $beta)}] }
    set each [expr {$beta / [llength $words]}]
    set g {}
    foreach w $words {
        set rs [grams $w $V $H]
        foreach r $rs {
            dict set g $r [expr {([dict exists $g $r] ? [dict get $g $r] : 0.0) + $each / [llength $rs]}]
        }
    }
    dict for {r w} $g { lappend out $r $w }
    return $out
}

# The typos of a name for the examples of the encoder: N texts, each with
# one change: two letters in the other order, a letter less, or a letter
# twice. The first word of a name of two words gets the change.
proc fm::meaning::misspell {name n} {
    set ws [split $name " "]
    set w [lindex $ws 0]
    set rest [lrange $ws 1 end]
    set L [string length $w]
    if {$L < 4} { return {} }
    set out {}
    for {set k 0} {[llength $out] < $n && $k < 3 * $n} {incr k} {
        set i [expr {1 + ($k * 7) % ($L - 2)}]
        switch -- [expr {$k % 3}] {
            0 { set t "[string range $w 0 $i-1][string index $w $i+1][string index $w $i][string range $w $i+2 end]" }
            1 { set t "[string range $w 0 $i-1][string range $w $i+1 end]" }
            2 { set t "[string range $w 0 $i][string index $w $i][string range $w $i+1 end]" }
        }
        set t [join [concat [list $t] $rest] " "]
        if {$t ne $name && $t ni $out} { lappend out $t }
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
# The made queries of the text TEXT of a description, at most N forms:
# with its first verb in the base form when it starts with a verb in the
# third person.
proc fm::meaning::made {text n} {
    regsub {[.!?;:].*$} [string trim $text] "" t
    set t [string tolower $t]
    if {[llength $t] < 2} { return {} }
    set v [lindex $t 0]
    set rest [lrange $t 1 end]
    if {[regexp {^(.*[^aeiou])ies$} $v -> b]} {
        set v ${b}y
    } elseif {[regexp {^(.*(?:ss|sh|ch|x|z))es$} $v -> b]} {
        set v $b
    } elseif {[regexp {^(.*[^s])s$} $v -> b] && $v ni {this its has was is}} {
        set v $b
    } else {
        return [lrange [list $t "what is $t"] 0 [expr {$n - 1}]]
    }
    set a "$v $rest"
    lrange [list $a "how do i $a" "how to $a" "a way to $a" "i want to $a" "$rest"] 0 [expr {$n - 1}]
}

proc fm::meaning::model {d model pages o {docs {}}} {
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
    set class {}
    set train {}
    set hold {}
    # The lines of the options of each page, for the made queries.
    set optlines {}
    foreach e [dict get $d entries] {
        lassign $e k path anchor title line
        if {[lindex $kinds $k] eq "option" && $line ne ""} { dict lappend optlines $path $line }
    }
    set n -1
    foreach e [dict get $d entries] {
        incr n
        lassign $e k path
        if {![dict exists $optlines $path]} { dict set optlines $path {} }
        lassign $e k path anchor title line
        set kind [lindex $kinds $k]
        if {$anchor ne "" || $kind eq "heading" || [dict exists $seen $path] || ![dict exists $pages $path]} { continue }
        set head [expr {[dict exists $desc $path] ? [dict get $desc $path] : $title}]
        set ht [concat [tokens $title $names $phrases] [tokens $head $names $phrases] [tokens $line $names $phrases]]
        set v [sparse $model $ids $ht]
        if {$v eq ""} { continue }
        dict set seen $path 1
        set c [llength $rows]
        dict set class $path $c
        lappend rows $v
        lappend nums $n
        lappend train [list $c [feats $model $ids $ht "$title $head $line" $o]]
        # The typos of the name of a command, for the subword rows.
        if {[dict get $o enc] && $kind in {command subcommand}} {
            foreach t [misspell [string tolower $title] [dict get $o typos]] {
                set q [feats $model $ids [tokens $t $names $phrases] $t $o]
                if {$q ne ""} { lappend train [list $c $q] }
            }
        }
        set j 0
        set scale [dict get $o scale]
        set cap [expr {$scale > 0 ? $scale * [dict get $o sentences] : [dict get $o sentences]}]
        foreach sent [sentences [dict get $pages $path]] {
            set ts [tokens $sent $names $phrases]
            if {[llength $ts] < 2} { continue }
            set q [feats $model $ids $ts $sent $o]
            if {$q eq ""} { continue }
            if {$j % 10 == 9} { lappend hold [list $c $q] } else { lappend train [list $c $q] }
            if {[incr j] >= $cap} { break }
        }
        # With scale > 0, the made queries of the entry: the forms of a
        # question from its description, and from the line of each of its
        # options ("Sorts a list." gives "sort a list", "how do I sort a
        # list", "how to sort a list", "a way to sort a list").
        if {$scale > 0} {
            foreach text [list $head {*}[dict get $optlines $path]] {
                foreach m [made $text $scale] {
                    set q [feats $model $ids [tokens $m $names $phrases] $m $o]
                    if {$q ne ""} { lappend train [list $c $q] }
                }
            }
        }
    }
    # The extra examples, at most pairmax for each entry.
    set npair 0
    set count {}
    foreach {path text} [pairs $d $docs $o] {
        if {![dict exists $class $path]} { continue }
        set c [dict get $class $path]
        if {[dict exists $count $c] && [dict get $count $c] >= [dict get $o pairmax]} { continue }
        set ts [tokens $text $names $phrases]
        if {[llength $ts] < 2} { continue }
        set q [feats $model $ids $ts $text $o]
        if {$q eq ""} { continue }
        dict incr count $c
        lappend train [list $c $q]
        incr npair
    }
    set N [llength $rows]
    set dims [dict get $o dims]
    # The start vector of each entry: the tf·idf mean of the token
    # vectors of its title, description, and line, at the length 1.
    set U [unit [pool [dict get $model vec] $rows]]
    set M [$T cast [$T onehot [$T flat [$T arange $dims i32]] $dims] f32]
    set sharp [dict get $o sharp]
    set V [llength [dict get $model words]]
    set E [dict get $model vec]
    # The encoder: subword rows after the token rows, and a layer of
    # `enc` units with relu, whose output adds to x·M. W2 starts at 0, so
    # the encoder starts as the linear model.
    set enc [dict get $o enc]
    if {$enc} {
        set H [dict get $o grams]
        set E [$T concat $E [$T randn [list $H $dims] -seed [expr {[dict get $o seed] + 7}] -std 0.01]]
        set W1 [$T randn [list $dims $enc] -seed [expr {[dict get $o seed] + 8}] -std [expr {1.0 / sqrt($dims)}]]
        set b1 [$T zeros [list 1 $enc]]
        set W2 [$T zeros [list $enc $dims]]
        set mW1 [$T zeros [list $dims $enc]]; set vW1 $mW1
        set mb1 [$T zeros [list 1 $enc]]; set vb1 $mb1
        set mW2 [$T zeros [list $enc $dims]]; set vW2 $mW2
    }
    set VE [lindex [$T shape $E] 0]
    set X [lmap x $train { lindex $x 1 }]
    set Y [lmap x $train { lindex $x 0 }]
    set ns [llength $Y]
    set B [dict get $o batch]
    set mU [$T zeros [list $N $dims]]; set vU $mU
    set mM [$T zeros [list $dims $dims]]; set vM $mM
    set mE [$T zeros [list $VE $dims]]; set vE $mE
    # With tune 0 the token vectors stay as they are.
    set tune [dict get $o tune]
    set rate [dict get $o srate]
    set step 0
    # With scale > 0, more epochs, and the best epoch on the held-out
    # sentences: the training stops after `patience` epochs with no gain.
    set epochs [dict get $o epochs]
    if {[dict get $o scale] > 0} { set epochs [expr {$epochs * 2 + 2}] }
    set best -1
    set worse 0
    for {set ep 0} {$ep < $epochs} {incr ep} {
        set order [$T flat [$T perm $ns [expr {[dict get $o seed] + $ep}]]]
        for {set at 0} {$at < $ns} {incr at $B} {
            set idx [lrange $order $at [expr {$at + $B - 1}]]
            lassign [pad [lmap i $idx { lindex $X $i }]] ids ws
            set q [pool $E {} $ids $ws]
            set Q [$T matmul $q $M]
            if {$enc} {
                set A [$T add [$T matmul $q $W1] $b1]
                set Hd [$T relu $A]
                set Q [$T add $Q [$T matmul $Hd $W2]]
            }
            set y [lmap i $idx { lindex $Y $i }]
            set P [$T softmax [$T mul [$T linear $Q $U] $sharp]]
            set G [$T mul [$T sub $P [$T onehot $y $N f32]] [expr {double($sharp) / [llength $idx]}]]
            set GU [$T matmul $G $U]
            set gU [$T matmul [$T transpose $G] $Q]
            set gM [$T matmul [$T transpose $q] $GU]
            set gx [$T linear $GU $M]
            set params {U gU mU vU M gM mM vM}
            if {$enc} {
                set gW2 [$T matmul [$T transpose $Hd] $GU]
                set gA [$T mul [$T linear $GU $W2] [$T step $A]]
                set gW1 [$T matmul [$T transpose $q] $gA]
                set gb1 [$T sum $gA -axis 0 -keepdims]
                set gx [$T add $gx [$T linear $gA $W1]]
                lappend params W1 gW1 mW1 vW1 b1 gb1 mb1 vb1 W2 gW2 mW2 vW2
            }
            if {$tune} {
                set gE [spread $gx $ids $ws $VE]
                lappend params E gE mE vE
            }
            incr step
            set c1 [expr {$rate / (1.0 - pow(0.9, $step))}]
            set c2 [expr {1.0 / (1.0 - pow(0.999, $step))}]
            foreach {P_ g m v} $params {
                set $m [$T axpby 0.9 [set $m] 0.1 [set $g]]
                set $v [$T axpby 0.999 [set $v] 0.001 [$T square [set $g]]]
                set $P_ [$T sub [set $P_] [$T div [$T mul [set $m] $c1] [$T add [$T sqrt [$T mul [set $v] $c2]] 1e-8]]]
            }
        }
        if {[dict get $o scale] > 0 && [llength $hold]} {
            set hx [pool $E [lmap x $hold { lindex $x 1 }]]
            set got [$T flat [$T argmax [$T linear [$T matmul $hx $M] $U] -axis 1]]
            set r 0
            foreach g $got x $hold { if {$g == [lindex $x 0]} { incr r } }
            if {$r > $best} {
                set best $r
                set worse 0
                set keep [list $U $M $E]
            } elseif {[incr worse] >= [dict get $o patience]} {
                break
            }
        }
    }
    if {[info exists keep]} { lassign $keep U M E }
    # The part of the held-out sentences with the right entry first.
    set right 0
    if {[llength $hold]} {
        set hx [pool $E [lmap x $hold { lindex $x 1 }]]
        set HQ [$T matmul $hx $M]
        if {$enc} { set HQ [$T add $HQ [$T matmul [$T relu [$T add [$T matmul $hx $W1] $b1]] $W2]] }
        foreach got [$T flat [$T argmax [$T linear $HQ $U] -axis 1]] x $hold {
            if {$got == [lindex $x 0]} { incr right }
        }
    }
    # The rows of T and of P at 8 bits. With the encoder, T is E, and the
    # file has M and the layer as 32-bit floats.
    set TM [expr {$enc ? $E : [$T matmul $E $M]}]
    lassign [q8 $TM] tok tokscale
    lassign [q8 $U] page pagescale
    set words [lmap w [dict get $model words] { string cat \" [string map {\\ \\\\ \" \\\"} $w] \" }]
    set idf [lmap x [dict get $model idf] { expr {round(10 * $x)} }]
    set b64 {x { binary encode base64 $x }}
    set encj ""
    if {$enc} {
        set f32 {X { binary encode base64 [binary format f* [::ztcl::tensor flat $X]] }}
        set encj "\"enc\":$enc,\"grams\":$H,\"beta\":[dict get $o beta],\n\"M\":\"[apply $f32 $M]\",\n\"W1\":\"[apply $f32 $W1]\",\n\"b1\":\"[apply $f32 $b1]\",\n\"W2\":\"[apply $f32 $W2]\",\n"
    }
    set json "{\"v\":[expr {$enc ? 4 : 3}],\"weight\":[dict get $o weight],\"dims\":$dims,\n$encj\"words\":\[[join $words ,]\],\n\"idf\":\[[join $idf ,]\],\n\"tok\":\"[apply $b64 $tok]\",\n\"tokscale\":\"[apply $b64 $tokscale]\",\n\"entries\":\"[apply $b64 [binary format s* $nums]]\",\n\"page\":\"[apply $b64 $page]\",\n\"pagescale\":\"[apply $b64 $pagescale]\"}\n"
    set stats [dict get $model stats]
    dict set stats entries $N
    dict set stats examples $ns
    dict set stats pairs $npair
    dict set stats held [llength $hold]
    dict set stats heldtop1 [expr {[llength $hold] ? round(100.0 * $right / [llength $hold]) : 0}]
    dict set stats bytes [string length $json]
    list $json $stats
}
