# SPDX-License-Identifier: MIT
#
# The model of text to UI: a tagger of tokens and a classifier of the
# relation, in ztcl::tensor. The forward pass records its ops on a tape
# of ztcl::tensor, and the tape gives the gradients (reverse-mode
# autograd). Training needs ztcl 1.0.0-beta.12 or later.
#
#   X0  the sum of the K feature embeddings of each token (V by d, hashed)
#   H1  relu of a convolution of width 5 over X0 (d to h)
#   G   the mean of H1 over the request; C = G Ug goes to each token
#   H2  relu of a convolution of width 5 over H1, plus C (h to h)
#   Z   the tag logits of each token: H2 Wo + bo (10 tags)
#   Y   the start logits of each token: H2 Wb + bb (2): whether the
#       token is the first token of the phrase of the second widget
#
# A batch puts its requests in one column of rows, with 4 zero rows
# between two requests. A width of 5 reads 2 rows on each side, and the
# rows between requests are zero after each layer, so no request reads
# another. The receptive field of a token is 9 tokens, and C gives each
# token the whole request. A convolution is one matmul: `window` puts the
# 5 shifted copies of its input side by side in the columns, and W has
# the 5 blocks of rows of the shifts.
#
# The embedding is one tensor of V rows. A step gathers the rows of the
# features of its batch (Eu), and the tape gives the gradient of Eu. Adam
# steps Eu and its moments, and `scatter` writes the rows back, so a step
# reads and writes only the rows of its batch.
#
# The tags give the slots: K T C S B are the kind, text, color, size,
# and bold words, and RB RA RL RR the words of a place with the relation
# of the second widget. The start head splits the request in the two
# widgets. A tagged word is copied (the text) or looked up in the closed
# lists of lex.tcl (the kind, color, size, weight). So each output is a
# valid program, and a word that the model never saw can be a text.

# The panel of a site runs these files in a build with no tensors too,
# with the rules.
catch {package require ztcl::tensor}

namespace eval t2u::model {
    if {[namespace exists ::ztcl::tensor]} { namespace path ::ztcl::tensor }
    variable gap 4
}

# A model dict with random weights. sizes: V d h.
proc t2u::model::init {V d h seed} {
    set NT [llength $::t2u::tags]
    set m [dict create V $V d $d h $h K $::t2u::K NT $NT]
    set e [randn [list $V $d] -seed $seed -std 0.1]
    dict set m emb [scatter $e {0} [zeros [list 1 $d]]]
    set s 0
    foreach {name shape} [list W1 [list [expr {5*$d}] $h] W2 [list [expr {5*$h}] $h] \
        Ug [list $h $h] Wo [list $h $NT] Wb [list $h 2]] {
        dict set m p $name [ztcl::tensor::init he $shape -seed [expr {$seed + [incr s]}]]
    }
    foreach {name n} [list b1 $h b2 $h bo $NT bb 2] {dict set m p $name [zeros $n]}
    return $m
}

# The state of training of a model: the optimizer of the weights, and
# the moments of the rows of the embedding.
proc t2u::model::trainer {m lr} {
    set E [dict get $m emb]
    dict create opt [optimizer adam -lr $lr] embM [zeros [shape $E]] embV [zeros [shape $E]] step 0
}

# The distinct ids of the list IDS in the order of their first place,
# and the place of each id of IDS in that list, as {list tensor}. The
# sort is stable, so the first element of each run of equal ids in the
# sorted order has its first place.
proc t2u::model::unique {ids} {
    set x [of $ids -dtype i32]
    set n [size $x]
    set o [argsort $x]
    set s [gather $x $o]
    # 1 at the start of each run of equal ids in the sorted order.
    set st [concat [of 1 -dtype i32 -shape 1] [sub 1 [eq [slice $s {1 end}] [slice $s {0 end-1}]]]]
    set starts [where $st]
    # The first place of each run, and the order of the runs by it.
    set rank [argsort [argsort [gather $o $starts]]]
    set uniq [flat [gather $s [gather $starts [argsort [gather $o $starts]]]]]
    # The run of each sorted element, its rank, and back to the order of IDS.
    set run [sub [cumsum $st] 1]
    list $uniq [gather [gather $rank $run] [argsort $o]]
}

# The batch of a list of examples {features tags starts}: the layout, the
# index lists of the features, the masks, and the gold.
proc t2u::model::batch {m exs} {
    variable gap
    set K [dict get $m K]
    set zrow [lrepeat $K 0]
    set all {}
    set mask {}
    set ys {}
    set member {}
    set ss {}
    set b 0
    set L 0
    foreach ex $exs {
        lassign $ex feats tags starts
        if {$b > 0} {
            for {set g 0} {$g < $gap} {incr g} {
                lappend all {*}$zrow
                lappend mask 0; lappend ys 0; lappend ss 0; lappend member -1
                incr L
            }
        }
        foreach f $feats t $tags st $starts {
            lappend ss $st
            lappend all {*}$f
            lappend mask 1
            lappend ys [lsearch -exact $::t2u::tags $t]
            lappend member $b
            incr L
        }
        incr b
    }
    lassign [unique [::concat 0 $all]] uniq code
    # idx: for each of the K features, its row of `uniq` for each row.
    set idx [tolist [transpose [reshape [slice $code {1 end}] [list $L $K]]]]
    # Pn: B by L, 1/T for the rows of each request. Pm: L by B, 0 or 1.
    if {$b == 1} {
        return [dict create L $L B 1 uniq $uniq idx $idx \
            mask [ones [list $L 1]] ys $ys ss $ss \
            Pn [full [list 1 $L] [expr {1.0 / $L}]] Pm [ones [list $L 1]] nreal $L]
    }
    # Pm is the onehot of the request of each row, times the mask, so a
    # gap row is 0. Pn is its transpose over the count of rows of each
    # request.
    set mk [reshape [of $mask] [list $L 1]]
    set Pm [mul [onehot [lmap x $member {expr {max($x, 0)}}] $b f32] [cast $mk f32]]
    set Pn [div [transpose $Pm] [reshape [sum $Pm -axis 0] [list $b 1]]]
    dict create L $L B $b uniq $uniq idx $idx \
        mask $mk ys $ys ss $ss Pn $Pn Pm $Pm
}

# A convolution of width 5 on tape t: the rows of X (L by in) with 2 zero
# rows on each side, the 5 shifts side by side (`window`, L by 5 in),
# times W.
proc t2u::model::conv {t X W L} {
    set in [lindex [shape [$t value $X]] 1]
    set z [$t const [zeros [list 2 $in]]]
    $t matmul [$t window [$t concat $z $X $z] 5] $W
}

# The forward pass on tape t, with the node Eu of the rows of the
# embedding of the batch and the dict p of the weight nodes. Gives the
# nodes {Z Y}.
proc t2u::model::forward {t bt Eu p} {
    set L [dict get $bt L]
    set X0 ""
    foreach ix [dict get $bt idx] {
        set g [$t gather $Eu $ix]
        set X0 [expr {$X0 eq "" ? $g : [$t add $X0 $g]}]
    }
    set mask [$t const [dict get $bt mask]]
    set X0 [$t mul $X0 $mask]
    set H1 [$t mul [$t relu [$t add [conv $t $X0 [dict get $p W1] $L] [dict get $p b1]]] $mask]
    set G [$t matmul [$t const [dict get $bt Pn]] $H1]
    set C [$t matmul $G [dict get $p Ug]]
    set A2 [$t add [$t add [conv $t $H1 [dict get $p W2] $L] [dict get $p b2]] \
        [$t matmul [$t const [dict get $bt Pm]] $C]]
    set H2 [$t mul [$t relu $A2] $mask]
    set Z [$t add [$t matmul $H2 [dict get $p Wo]] [dict get $p bo]]
    set Y [$t add [$t matmul $H2 [dict get $p Wb]] [dict get $p bb]]
    list $Z $Y
}

# The loss of a batch on tape t: the mean cross-entropy of the tags and
# of the starts over the real tokens. Gives {loss Eu p}, with the nodes
# of the rows of the embedding and of the weights.
proc t2u::model::loss {t m bt} {
    set Eu [$t param [gather [dict get $m emb] [dict get $bt uniq]]]
    set p [$t params [dict get $m p]]
    lassign [forward $t $bt $Eu $p] Z Y
    set w [dict get $bt mask]
    set l [$t add [$t xent $Z [dict get $bt ys] -weights $w] [$t xent $Y [dict get $bt ss] -weights $w]]
    list $l $Eu $p
}

# One step of training on a batch. Gives {model state loss}.
proc t2u::model::trainStep {m st bt} {
    set t [tape]
    lassign [loss $t $m $bt] l Eu p
    $t backward $l
    set lv [item [$t value $l]]
    lassign [update [dict get $st opt] [dict get $m p] [$t grads $p]] opt ps
    dict set m p $ps
    dict set st opt $opt
    # Adam on the rows of the batch, with the same step and options as
    # the weights.
    set o [dict get $opt opts]
    set ids [dict get $bt uniq]
    lassign [adam [$t value $Eu] [$t grad $Eu] [gather [dict get $st embM] $ids] \
        [gather [dict get $st embV] $ids] [dict get $opt step] -lr [dict get $o -lr]] Eu2 Mu Vu
    $t destroy
    dict set m emb [scatter [dict get $m emb] $ids $Eu2]
    dict set st embM [scatter [dict get $st embM] $ids $Mu]
    dict set st embV [scatter [dict get $st embV] $ids $Vu]
    list $m $st $lv
}

# The tape of a run with no training: each op is the tensor command of
# the same name on the values, and a node is its value. So a request
# runs `forward` with no record and no extra cost.
proc t2u::model::eager {method args} {
    switch -- $method {
        const - value { lindex $args 0 }
        default { ::ztcl::tensor::$method {*}$args }
    }
}

# The tag probabilities and relation probabilities of one request.
proc t2u::model::run {m toks} {
    set feats [t2u::features $toks [dict get $m V]]
    set tags [lrepeat [llength $toks] O]
    set bt [batch $m [list [list $feats $tags [lrepeat [llength $toks] 0]]]]
    set Eu [gather [dict get $m emb] [dict get $bt uniq]]
    lassign [forward t2u::model::eager $bt $Eu [dict get $m p]] Z Y
    list [tolist [softmax $Z]] [tolist [softmax $Y]] $feats
}

# The raw program of a request from the model: {program conf unknown}.
# When the relation tags have a sum of 0.5 or more, the token with the
# best start probability splits the request: the slots before it are of
# the first widget, the slots from it are of the second. The relation is
# the relation tag with the largest sum of probabilities.
proc t2u::model::predict {m text} {
    set toks [t2u::tokens $text]
    if {![llength $toks]} {return [list [t2u::canon [t2u::widget] "" none] 0.0 {}]}
    lassign [run $m $toks] P Sp feats
    # The grammar: a request of two widgets has a word of a place, and
    # a request of one widget has none. So the sum of the relation tags
    # decides whether there is a second widget, and the start head says
    # where its phrase starts.
    set rsum 0.0
    foreach probs $P {
        foreach r {RB RA RL RR} {set rsum [expr {$rsum + [lindex $probs [lsearch -exact $::t2u::tags $r]]}]}
    }
    set split -1
    set sbest -1
    if {$rsum >= 0.5} {
        set i 0
        foreach sp $Sp {
            if {$i > 0 && [lindex $sp 1] > $sbest} {set sbest [lindex $sp 1]; set split $i}
            incr i
        }
    }
    set conf [expr {min(1.0, max($rsum, 1.0 - $rsum))}]
    if {$split >= 0} {set conf [expr {min($conf, $sbest)}]}
    set slots [dict create]
    set relp [dict create RB 0.0 RA 0.0 RL 0.0 RR 0.0]
    set unknown {}
    set i 0
    foreach t $toks probs $P f $feats {
        set best 0
        for {set j 1} {$j < [llength $probs]} {incr j} {
            if {[lindex $probs $j] > [lindex $probs $best]} {set best $j}
        }
        foreach r {RB RA RL RR} {
            dict set relp $r [expr {[dict get $relp $r] + [lindex $probs [lsearch -exact $::t2u::tags $r]]}]
        }
        set conf [expr {min($conf, [lindex $probs $best])}]
        set tag [lindex $::t2u::tags $best]
        set n [expr {$split >= 0 && $i >= $split ? 2 : 1}]
        incr i
        if {$tag eq "O"} {
            if {[dict exists $m seen] && ![dict exists [dict get $m seen] [lindex $f 0]] &&
                [string is alpha -strict $t]} {lappend unknown $t}
            continue
        }
        if {$t eq "\"" || [string match R? $tag]} continue
        dict lappend slots $tag$n $t
    }
    set ws {}
    foreach n {1 2} {
        if {$n == 2 && $split < 0} {lappend ws ""; continue}
        set w [t2u::widget]
        if {[dict exists $slots K$n]} {
            # The first run of kind words that names a kind: a kind
            # phrase of two words, or one word.
            set k ""
            set ks [dict get $slots K$n]
            for {set j 0} {$k eq "" && $j < [llength $ks]} {incr j} {
                set two [string tolower [join [lrange $ks $j $j+1]]]
                foreach {kind kws} $::t2u::kindWords {if {$two in $kws && [llength $two] == 2} {set k $kind}}
                if {$k eq ""} {set k [t2u::kindOf [lindex $ks $j]]}
            }
            if {$k ne ""} {dict set w kind $k}
        }
        if {[dict exists $slots T$n]} {dict set w text [join [dict get $slots T$n]]}
        if {[dict exists $slots C$n]} {
            foreach x [dict get $slots C$n] {if {[set c [t2u::colorOf $x]] ne ""} {dict set w color $c}}
        }
        if {[dict exists $slots S$n]} {
            foreach x [dict get $slots S$n] {if {[set s [t2u::sizeOf $x]] ne ""} {dict set w size $s}}
        }
        if {[dict exists $slots B$n]} {dict set w weight bold}
        lappend ws $w
    }
    lassign $ws w1 w2
    set rel none
    if {$w2 ne ""} {
        set rel below
        set bestp 0.5
        foreach r {RB RA RL RR} name {below above left right} {
            if {[dict get $relp $r] > $bestp} {set bestp [dict get $relp $r]; set rel $name}
        }
    }
    list [t2u::canon $w1 $w2 $rel] $conf $unknown
}

# The model file: a header line (a Tcl dict) and the bytes. Each matrix
# row has one scale: q = round(w / s) + 128 in a byte, s = max|row| / 127.
# The biases are f32.
proc t2u::model::save {m} {
    set hdr [dict create V [dict get $m V] d [dict get $m d] h [dict get $m h] \
        K [dict get $m K] NT [dict get $m NT] parts {}]
    set body ""
    set tensors [list emb [dict get $m emb]]
    dict for {k v} [dict get $m p] {lappend tensors $k $v}
    foreach {k v} $tensors {
        set sh [shape $v]
        if {[llength $sh] == 1} {
            append body [bytes $v]
            dict lappend hdr parts [list $k f32 $sh]
            continue
        }
        set mx [max [abs $v] -axis 1 -keepdims]
        set s [div [maximum $mx 1e-12] 127.0]
        set q [add [div $v $s] 128.0]
        # Round to the nearest integer in 1..255.
        set qi [cast [add $q 0.5] i32]
        set qi [maximum [minimum $qi 255] 1]
        set by [binary format c* [flat $qi]]
        append body [bytes [reshape $s [lindex $sh 0]]] $by
        dict lappend hdr parts [list $k i8 $sh]
    }
    # The bitmap of the word features of the train words.
    set V [dict get $m V]
    set bits [lrepeat [expr {($V + 7) / 8}] 0]
    if {[dict exists $m seen]} {
        foreach id [dict keys [dict get $m seen]] {
            lset bits [expr {$id / 8}] [expr {[lindex $bits [expr {$id / 8}]] | (1 << ($id % 8))}]
        }
    }
    append body [binary format c* $bits]
    return "[list $hdr]\n$body"
}

proc t2u::model::load {data} {
    set nl [string first \n $data]
    set hdr [lindex [string range $data 0 $nl-1] 0]
    set pos [expr {$nl + 1}]
    set m [dict create V [dict get $hdr V] d [dict get $hdr d] h [dict get $hdr h] \
        K [dict get $hdr K] NT [dict get $hdr NT]]
    foreach part [dict get $hdr parts] {
        lassign $part k type sh
        set n [expr [join $sh *]]
        if {$type eq "f32"} {
            set v [raw f32 $sh [string range $data $pos [expr {$pos + 4*$n - 1}]]]
            incr pos [expr {4*$n}]
        } else {
            set r [lindex $sh 0]
            set s [raw f32 [list $r 1] [string range $data $pos [expr {$pos + 4*$r - 1}]]]
            incr pos [expr {4*$r}]
            set q [frombytes [string range $data $pos [expr {$pos + $n - 1}]] $sh]
            incr pos $n
            set v [mul [sub $q 128.0] $s]
        }
        if {$k eq "emb"} {dict set m emb $v} else {dict set m p $k $v}
    }
    set V [dict get $m V]
    binary scan [string range $data $pos end] cu* bits
    set seen [dict create]
    for {set id 0} {$id < $V} {incr id} {
        if {[lindex $bits [expr {$id / 8}]] & (1 << ($id % 8))} {dict set seen $id 1}
    }
    dict set m seen $seen
    return $m
}
