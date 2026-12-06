# SPDX-License-Identifier: MIT
#
# The model of text to UI: a tagger of tokens and a classifier of the
# relation, in ztcl::tensor, with a hand-written backward pass.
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
# token the whole request.
#
# The embedding is a list of row tensors. A step reads only the rows of
# the features of its batch, and its Adam update writes only them.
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
    set m [dict create V $V d $d h $h K $::t2u::K NT $NT step 0]
    set e [randn [list $V $d] -seed $seed -std 0.1]
    set rows [rowbytes $e]
    lset rows 0 [zeros $d]
    dict set m emb $rows
    dict set m embM [lrepeat $V [zeros $d]]
    dict set m embV [lrepeat $V [zeros $d]]
    set s 0
    foreach {name shape fan} [list \
        W1 [list [expr {5*$d}] $h] [expr {5*$d}] \
        W2 [list [expr {5*$h}] $h] [expr {5*$h}] \
        Ug [list $h $h] $h Wo [list $h $NT] $h Wb [list $h 2] $h] {
        dict set m p $name [mul [randn $shape -seed [expr {$seed + [incr s]}]] [expr {sqrt(2.0 / $fan)}]]
    }
    foreach {name n} [list b1 $h b2 $h bo $NT bb 2] {dict set m p $name [zeros $n]}
    dict for {k v} [dict get $m p] {
        dict set m m $k [zeros [shape $v]]
        dict set m v $k [zeros [shape $v]]
    }
    return $m
}

# The batch of a list of examples {features tags starts}: the layout, the
# index lists of the features, the masks, and the gold.
proc t2u::model::batch {m exs} {
    variable gap
    set K [dict get $m K]
    set uniq [dict create 0 0]
    set idx [lrepeat $K {}]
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
                for {set k 0} {$k < $K} {incr k} {lset idx $k end+1 0}
                lappend mask 0; lappend ys 0; lappend ss 0; lappend member -1
                incr L
            }
        }
        foreach f $feats t $tags st $starts {
            lappend ss $st
            for {set k 0} {$k < $K} {incr k} {
                set id [lindex $f $k]
                if {![dict exists $uniq $id]} {dict set uniq $id [dict size $uniq]}
                lset idx $k end+1 [dict get $uniq $id]
            }
            lappend mask 1
            lappend ys [lsearch -exact $::t2u::tags $t]
            lappend member $b
            incr L
        }
        incr b
    }
    # Pn: B by L, 1/T for the rows of each request. Pm: L by B, 0 or 1.
    if {$b == 1} {
        return [dict create L $L B 1 uniq [dict keys $uniq] idx $idx \
            mask [ones [list $L 1]] ys $ys ss $ss \
            Pn [full [list 1 $L] [expr {1.0 / $L}]] Pm [ones [list $L 1]] nreal $L]
    }
    set pn {}
    for {set i 0} {$i < $b} {incr i} {
        set cnt [llength [lsearch -all -exact $member $i]]
        lappend pn [lmap x $member {expr {$x == $i ? 1.0 / $cnt : 0.0}}]
    }
    set pm [lmap x $member {
        set r [lrepeat $b 0.0]
        if {$x >= 0} {lset r $x 1.0}
        set r
    }]
    dict create L $L B $b uniq [dict keys $uniq] idx $idx \
        mask [reshape [of $mask] [list $L 1]] ys $ys ss $ss \
        Pn [of [::concat {*}$pn] -shape [list $b $L]] Pm [of [::concat {*}$pm] -shape [list $L $b]] nreal [llength [lsearch -all -exact $mask 1]]
}

# The rows k..k+L-1 of X with 2 zero rows on each side.
proc t2u::model::pad2 {X} {
    set w [lindex [shape $X] 1]
    concat [zeros [list 2 $w]] $X [zeros [list 2 $w]]
}

# A convolution of width 5: the sum of the 5 shifted products.
proc t2u::model::conv {Xp W L} {
    set in [lindex [shape $Xp] 1]
    set out {}
    for {set k 0} {$k < 5} {incr k} {
        set Wk [rows $W [expr {$k*$in}] [expr {$k*$in + $in - 1}]]
        set y [matmul [rows $Xp $k [expr {$k + $L - 1}]] $Wk]
        set out [expr {$k == 0 ? $y : [add $out $y]}]
    }
    return $out
}

# The forward pass. Gives a dict of the values the backward pass needs.
proc t2u::model::forward {m bt} {
    set p [dict get $m p]
    set L [dict get $bt L]
    set rowsE [lmap id [dict get $bt uniq] {lindex [dict get $m emb] $id}]
    set Eu [fromrows f32 [dict get $m d] $rowsE]
    set X0 {}
    foreach ix [dict get $bt idx] {
        set g [gather $Eu $ix]
        set X0 [expr {$X0 eq "" ? $g : [add $X0 $g]}]
    }
    set mask [dict get $bt mask]
    set X0 [mul $X0 $mask]
    set X0p [pad2 $X0]
    set A1 [add [conv $X0p [dict get $p W1] $L] [dict get $p b1]]
    set H1 [mul [relu $A1] $mask]
    set G [matmul [dict get $bt Pn] $H1]
    set C [matmul $G [dict get $p Ug]]
    set H1p [pad2 $H1]
    set A2 [add [add [conv $H1p [dict get $p W2] $L] [dict get $p b2]] [matmul [dict get $bt Pm] $C]]
    set H2 [mul [relu $A2] $mask]
    set Z [add [matmul $H2 [dict get $p Wo]] [dict get $p bo]]
    set Y [add [matmul $H2 [dict get $p Wb]] [dict get $p bb]]
    dict create Eu $Eu X0p $X0p A1 $A1 H1 $H1 H1p $H1p G $G A2 $A2 H2 $H2 Z $Z Y $Y
}

# The shifted sum of the backward pass of a convolution: the gradient of
# the unpadded input from the gradient of the output.
proc t2u::model::convBack {dA W in L} {
    set acc {}
    for {set k 0} {$k < 5} {incr k} {
        set Wk [rows $W [expr {$k*$in}] [expr {$k*$in + $in - 1}]]
        set d [linear $dA $Wk]
        # Row r of d goes to the padded row r + k, the unpadded row r + k - 2.
        set parts {}
        if {$k > 0} {lappend parts [zeros [list $k $in]]}
        lappend parts $d
        if {$k < 4} {lappend parts [zeros [list [expr {4 - $k}] $in]]}
        set s [concat {*}$parts]
        set acc [expr {$acc eq "" ? $s : [add $acc $s]}]
    }
    rows $acc 2 [expr {$L + 1}]
}

proc t2u::model::convGradW {Xp dA L} {
    set gs {}
    for {set k 0} {$k < 5} {incr k} {
        lappend gs [matmul [transpose [rows $Xp $k [expr {$k + $L - 1}]]] $dA]
    }
    concat {*}$gs
}

# One step of training on a batch. Gives {model loss}.
proc t2u::model::trainStep {m bt lr} {
    set f [forward $m $bt]
    set p [dict get $m p]
    set L [dict get $bt L]; set B [dict get $bt B]
    set d [dict get $m d]; set h [dict get $m h]; set NT [dict get $m NT]
    set mask [dict get $bt mask]
    set nreal [dict get $bt nreal]
    # The tag loss and its gradient.
    set Z [dict get $f Z]
    set lsm [logsoftmax $Z]
    set ys [dict get $bt ys]
    set lt [expr {-[item [sum [mul [reshape [pick $lsm $ys] [list $L 1]] $mask]]] / $nreal}]
    set dZ [div [mul [sub [softmax $Z] [onehot $ys $NT]] $mask] $nreal]
    set Y [dict get $f Y]
    set ss [dict get $bt ss]
    set lr_ [expr {-[item [sum [mul [reshape [pick [logsoftmax $Y] $ss] [list $L 1]] $mask]]] / $nreal}]
    set dY [div [mul [sub [softmax $Y] [onehot $ss 2]] $mask] $nreal]
    set g [dict create]
    set H2 [dict get $f H2]
    dict set g Wo [matmul [transpose $H2] $dZ]
    dict set g bo [sum $dZ -axis 0]
    dict set g Wb [matmul [transpose $H2] $dY]
    dict set g bb [sum $dY -axis 0]
    set dH2 [add [linear $dZ [dict get $p Wo]] [linear $dY [dict get $p Wb]]]
    set dA2 [mul [mul $dH2 [step [dict get $f A2]]] $mask]
    dict set g W2 [convGradW [dict get $f H1p] $dA2 $L]
    dict set g b2 [sum $dA2 -axis 0]
    set dC [matmul [transpose [dict get $bt Pm]] $dA2]
    dict set g Ug [matmul [transpose [dict get $f G]] $dC]
    set dG [linear $dC [dict get $p Ug]]
    set dH1 [add [convBack $dA2 [dict get $p W2] $h $L] [matmul [transpose [dict get $bt Pn]] $dG]]
    set dA1 [mul [mul $dH1 [step [dict get $f A1]]] $mask]
    dict set g W1 [convGradW [dict get $f X0p] $dA1 $L]
    dict set g b1 [sum $dA1 -axis 0]
    set dX0 [mul [convBack $dA1 [dict get $p W1] $d $L] $mask]
    # The gradient of the rows of the embedding of this batch.
    set U [llength [dict get $bt uniq]]
    set dEu {}
    foreach ix [dict get $bt idx] {
        set s [matmul [transpose [onehot $ix $U]] $dX0]
        set dEu [expr {$dEu eq "" ? $s : [add $dEu $s]}]
    }
    # Adam.
    dict incr m step
    set t [dict get $m step]
    set b1 0.9; set b2 0.999; set eps 1e-8
    set lrt [expr {$lr * sqrt(1 - pow($b2, $t)) / (1 - pow($b1, $t))}]
    dict for {k gk} $g {
        set mk [axpby $b1 [dict get $m m $k] [expr {1 - $b1}] $gk]
        set vk [axpby $b2 [dict get $m v $k] [expr {1 - $b2}] [mul $gk $gk]]
        dict set m m $k $mk
        dict set m v $k $vk
        dict set m p $k [sub [dict get $m p $k] [mul [div $mk [add [sqrt $vk] $eps]] $lrt]]
    }
    set ids [dict get $bt uniq]
    set Mu [fromrows f32 $d [lmap id $ids {lindex [dict get $m embM] $id}]]
    set Vu [fromrows f32 $d [lmap id $ids {lindex [dict get $m embV] $id}]]
    set Mu [axpby $b1 $Mu [expr {1 - $b1}] $dEu]
    set Vu [axpby $b2 $Vu [expr {1 - $b2}] [mul $dEu $dEu]]
    set Eu [sub [dict get $f Eu] [mul [div $Mu [add [sqrt $Vu] $eps]] $lrt]]
    set emb [dict get $m emb]; set em [dict get $m embM]; set ev [dict get $m embV]
    dict unset m emb; dict unset m embM; dict unset m embV
    foreach id $ids r [rowbytes $Eu] rm [rowbytes $Mu] rv [rowbytes $Vu] {
        if {$id == 0} continue
        lset emb $id $r; lset em $id $rm; lset ev $id $rv
    }
    dict set m emb $emb; dict set m embM $em; dict set m embV $ev
    list $m [expr {$lt + $lr_}]
}

# The tag probabilities and relation probabilities of one request.
proc t2u::model::run {m toks} {
    set feats [t2u::features $toks [dict get $m V]]
    set tags [lrepeat [llength $toks] O]
    set bt [batch $m [list [list $feats $tags [lrepeat [llength $toks] 0]]]]
    set f [forward $m $bt]
    list [tolist [softmax [dict get $f Z]]] [tolist [softmax [dict get $f Y]]] $feats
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
    set E [fromrows f32 [dict get $m d] [dict get $m emb]]
    set tensors [list emb $E]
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
        if {$k eq "emb"} {dict set m emb [rowbytes $v]} else {dict set m p $k $v}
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
