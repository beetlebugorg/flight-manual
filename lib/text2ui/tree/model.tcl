# SPDX-License-Identifier: MIT
#
# The model of text to UI for complex windows (docs/dev/text-to-ui-complex.md):
# a parser of a graph over the tokens of a request, in ztcl::tensor.
#
#   X   the sum of the K hashed feature rows of each token (V by d)
#   H1  relu of a convolution of width 5 over X (d to h)
#   H2  relu of a convolution of width 5 over H1 (h to h), plus H1
#   H3  layernorm of H2 plus one head of attention over the request
#   Zt  the tag logits of each token: H3 Wt + bt (11 tags of read.tcl)
#   Zp  the parent logits of each pair of tokens (i, j): the bilinear
#       score (H3 Wp)_i . (H3 Wc)_j, plus a bias for the column j, plus
#       a bias for the distance j - i in 33 buckets
#
# A batch puts each request in a block of rows of one length (batch
# below). A convolution of width 5 reads 2 rows on each side, and a mask
# sets the rows between requests to zero after each layer, so no request
# reads another. The attention and the parent logits are batches of one
# matrix for each request (rank 3).
#
# The tape of ztcl::tensor gives the gradients, so the backward pass is
# not written by hand. The model file has each matrix as bytes with one
# scale for each row (int8), and each vector as f32.

catch {package require ztcl::tensor}

namespace eval t2t::model {
    if {[namespace exists ::ztcl::tensor]} { namespace path ::ztcl::tensor }
    variable K 10
    variable featMemo {}
    variable tagIndex {}
    set i 0
    foreach t $::t2t::tags {dict set tagIndex $t $i; incr i}
    unset i t
    variable maxDist 16
}

# ---------------------------------------------------------------------
# Features

# The class of a word in the lexicon.
proc t2t::model::wordClass {w} {
    set lw [string tolower $w]
    if {[t2t::countOf $lw] ne ""} {return count}
    set k [t2t::kindOf $lw]
    if {$k ne ""} {
        if {[t2t::isContainer $k]} {return container}
        return kind
    }
    if {[llength [t2t::placeOf $lw]]} {return place}
    if {$lw in {with containing has have says saying labeled labelled called named titled reading
            for that shows showing and plus or then also under below in on}} {return func:$lw}
    if {[regexp {^[.,;:!?/()]$} $w]} {return mark:$w}
    if {$w eq "\""} {return quote}
    return none
}

# The shape of a token.
proc t2t::model::shapeOf {w} {
    if {[string is digit -strict $w]} {return digit}
    if {[regexp {^[A-Z]+$} $w] && [string length $w] > 1} {return caps}
    if {[regexp {^[A-Z]} $w]} {return cap}
    if {[regexp {^[a-z]+$} $w]} {return lower}
    return other
}

# The feature ids of each token of a request: a list of K ids in
# 1..V-1 for ROOT and for each token.
proc t2t::model::features {toks V} {
    variable featMemo
    set out [list [lrepeat $::t2t::model::K [expr {[t2t::hash ROOT] % ($V - 1) + 1}]]]
    set n [llength $toks]
    set inq 0
    for {set i 0} {$i < $n} {incr i} {
        set w [lindex $toks $i]
        set prev [expr {$i > 0 ? [string tolower [lindex $toks [expr {$i-1}]]] : "<s>"}]
        set next [expr {$i + 1 < $n ? [string tolower [lindex $toks [expr {$i+1}]]] : "</s>"}]
        if {$w eq "\""} {set inq [expr {!$inq}]}
        set key $w
        if {![dict exists $featMemo $key]} {
            set lw [string tolower $w]
            set f [list w:$lw p:[string range $lw 0 2] s:[string range $lw end-2 end] \
                k:[regsub -all {(.)\1+} [regsub -all {[aeiouy]} $lw ""] {\1}] \
                h:[shapeOf $w] c:[wordClass $w]]
            dict set featMemo $key [lmap x $f {expr {[t2t::hash $x] % ($V - 1) + 1}}]
        }
        set ids [dict get $featMemo $key]
        set lw [string tolower $w]
        foreach x [list b:$prev|$lw a:$lw|$next q:$inq:[expr {$i == 0}]] {
            if {![dict exists $featMemo $x]} {dict set featMemo $x [expr {[t2t::hash $x] % ($V - 1) + 1}]}
            lappend ids [dict get $featMemo $x]
        }
        # The class of the next word.
        set nc nc:[wordClass [expr {$i + 1 < $n ? [lindex $toks [expr {$i+1}]] : ""}]]
        if {![dict exists $featMemo $nc]} {dict set featMemo $nc [expr {[t2t::hash $nc] % ($V - 1) + 1}]}
        lappend ids [dict get $featMemo $nc]
        lappend out $ids
    }
    if {[dict size $featMemo] > 200000} {set featMemo {}}
    return $out
}

# ---------------------------------------------------------------------
# The parameters

proc t2t::model::create {V d h a seed} {
    variable K
    set p [dict create]
    dict set p E [mul [randn [list $V $d] -seed $seed] 0.1]
    dict set p W1 [init he [list [expr {5*$d}] $h] -seed [incr seed]]
    dict set p b1 [zeros $h]
    dict set p W2 [mul [init he [list [expr {5*$h}] $h] -seed [incr seed]] 0.5]
    dict set p b2 [zeros $h]
    foreach k {Wq Wk Wv Wo} {dict set p $k [init glorot [list $h $h] -seed [incr seed]]}
    dict set p lw [ones $h]
    dict set p lb [zeros $h]
    dict set p Wt [init glorot [list $h [llength $::t2t::tags]] -seed [incr seed]]
    dict set p bt [zeros [llength $::t2t::tags]]
    dict set p Wp [init glorot [list $h $a] -seed [incr seed]]
    dict set p Wc [init glorot [list $h $a] -seed [incr seed]]
    dict set p wcol [init glorot [list $h 1] -seed [incr seed]]
    dict set p D [zeros [list [expr {2*$::t2t::model::maxDist + 1}] 1]]
    dict create V $V d $d h $h a $a K $K p $p
}

proc t2t::model::paramCount {m} {
    set n 0
    dict for {k v} [dict get $m p] {incr n [size $v]}
    return $n
}

# ---------------------------------------------------------------------
# A batch

# reqs: a list of dicts with toks, and for training tags and parents.
# A request can have its feature ids in feats (from features).
#
# Each request has a block of Lb rows: 2 zero rows, ROOT, its tokens, and
# zero rows up to Lb. Lb is the length of the longest request of the
# batch plus 5. The B blocks follow each other, so the convolutions run
# on one matrix of B * Lb rows. The attention and the parent scores are
# batches of B matrices of Lb by Lb (rank 3), with a bias of -1e9 for
# each column that is not a token or ROOT of the block.
proc t2t::model::batch {m reqs {train 1}} {
    variable tagIndex
    set V [dict get $m V]
    set K [dict get $m K]
    set B [llength $reqs]
    set L 0
    foreach q $reqs {set L [expr {max($L, [llength [dict get $q toks]])}]}
    set Lb [expr {$L + 5}]
    set zeroRow [lrepeat $K 0]
    set idx {}; set mask {}; set colb {}
    set tl {}; set tw {}; set pl {}; set pw {}
    foreach q $reqs {
        set toks [dict get $q toks]
        if {[dict exists $q feats]} {
            set feats [dict get $q feats]
        } else {
            set feats [features $toks $V]
        }
        set n [llength $feats]
        for {set r 0} {$r < $Lb} {incr r} {
            set i [expr {$r - 2}]
            if {$i < 0 || $i >= $n} {
                lappend idx {*}$zeroRow; lappend mask 0; lappend colb -1e9
                lappend tl 0; lappend tw 0; lappend pl 0; lappend pw 0
                continue
            }
            lappend idx {*}[lindex $feats $i]
            lappend mask 1
            lappend colb 0
            if {$train && $i > 0} {
                lappend tl [dict get $tagIndex [lindex [dict get $q tags] $i-1]]
                lappend tw 1
                set p [lindex [dict get $q parents] $i-1]
                if {$p >= 0} {
                    lappend pl [expr {$p + 2}]
                    lappend pw 1
                } else {
                    lappend pl 0; lappend pw 0
                }
            } else {
                lappend tl 0; lappend tw 0; lappend pl 0; lappend pw 0
            }
        }
    }
    set N [expr {$B * $Lb}]
    set md $::t2t::model::maxDist
    set dl {}
    for {set i 0} {$i < $Lb} {incr i} {
        for {set j 0} {$j < $Lb} {incr j} {
            lappend dl [expr {min(max($j - $i, -$md), $md) + $md}]
        }
    }
    dict create N $N B $B Lb $Lb idx [of $idx -dtype i32] \
        mask [reshape [of $mask -dtype f32] [list $N 1]] \
        bias [reshape [of $colb -dtype f32] [list $B 1 $Lb]] \
        didx [of $dl -dtype i32] tl $tl tw [of $tw -dtype f32] pl $pl pw [of $pw -dtype f32]
}

# The model with its params on DEV (cpu or gpu).
proc t2t::model::place {m dev} {
    dict set m p [dict map {k v} [dict get $m p] {::ztcl::tensor::to $dev $v}]
    return $m
}

# The device of the model: gpu when the params are there.
proc t2t::model::device {m} {
    ::ztcl::tensor::device [dict get $m p E]
}
proc t2t::model::on {m x} {
    if {[device $m] eq "gpu"} {return [::ztcl::tensor::to gpu $x]}
    return $x
}

# ---------------------------------------------------------------------
# The forward pass on a tape. n is a dict of the param nodes. Gives the
# nodes of the tag logits (N by tags) and of the parent logits (N by Lb).

proc t2t::model::forward {t n m b} {
    set N [dict get $b N]; set B [dict get $b B]; set Lb [dict get $b Lb]
    set d [dict get $m d]; set h [dict get $m h]; set K [dict get $m K]
    set mask [$t const [on $m [dict get $b mask]]]
    set X [$t gather [dict get $n E] [on $m [dict get $b idx]]]
    set X [$t sum [$t reshape $X [list $N $K $d]] -axis 1]
    set X [$t mul $X $mask]
    set z2h [$t const [on $m [zeros [list 2 $h]]]]
    set H1 [$t relu [$t add [$t matmul [$t window $X 5] [dict get $n W1]] [dict get $n b1]]]
    set H1 [$t mul [$t concat $z2h $H1 $z2h] $mask]
    set H2 [$t relu [$t add [$t matmul [$t window $H1 5] [dict get $n W2]] [dict get $n b2]]]
    set H2 [$t mul [$t add [$t concat $z2h $H2 $z2h] $H1] $mask]
    set bias [$t const [on $m [dict get $b bias]]]
    set r3 [list $B $Lb $h]
    set Q [$t reshape [$t matmul $H2 [dict get $n Wq]] $r3]
    set Kk [$t reshape [$t matmul $H2 [dict get $n Wk]] $r3]
    set Vv [$t reshape [$t matmul $H2 [dict get $n Wv]] $r3]
    set S [$t add [$t mul [$t linear $Q $Kk] [expr {1.0 / sqrt($h)}]] $bias]
    set C [$t reshape [$t matmul [$t softmax $S] $Vv] [list $N $h]]
    set C [$t matmul $C [dict get $n Wo]]
    set H3 [$t layernorm [$t add $H2 $C] [dict get $n lw] [dict get $n lb] 1e-5]
    set H3 [$t mul $H3 $mask]
    set Zt [$t add [$t matmul $H3 [dict get $n Wt]] [dict get $n bt]]
    set a [dict get $m a]
    set A [$t reshape [$t matmul $H3 [dict get $n Wp]] [list $B $Lb $a]]
    set Bc [$t reshape [$t matmul $H3 [dict get $n Wc]] [list $B $Lb $a]]
    set col [$t reshape [$t matmul $H3 [dict get $n wcol]] [list $B 1 $Lb]]
    set dist [$t reshape [$t gather [dict get $n D] [on $m [dict get $b didx]]] [list 1 $Lb $Lb]]
    set Zp [$t add [$t add [$t add [$t linear $A $Bc] $col] $dist] $bias]
    list $Zt [$t reshape $Zp [list $N $Lb]]
}

# One step of training. Gives the new model, the optimizer state, and
# the loss.
proc t2t::model::step {m opt reqs} {
    set b [batch $m $reqs]
    set t [tape]
    set n [$t params [dict get $m p]]
    lassign [forward $t $n $m $b] Zt Zp
    set lt [$t xent $Zt [on $m [of [dict get $b tl] -dtype i32]] -weights [on $m [dict get $b tw]]]
    set lp [$t xent $Zp [on $m [of [dict get $b pl] -dtype i32]] -weights [on $m [dict get $b pw]]]
    set loss [$t add $lt $lp]
    $t backward $loss
    lassign [update $opt [dict get $m p] [$t grads $n]] opt p
    set lv [list [item [$t value $lt]] [item [$t value $lp]]]
    $t destroy
    dict set m p $p
    list $m $opt $lv
}

# The probabilities of a list of requests: for each request a dict with
# tags (a list of the probabilities of the tags of each token) and
# parents (for each token the probabilities of ROOT and of each token).
proc t2t::model::predict {m reqs} {
    set b [batch $m $reqs 0]
    set t [tape]
    set n [dict map {k v} [dict get $m p] {$t const $v}]
    lassign [forward $t $n $m $b] Zt Zp
    set Pt [to cpu [softmax [$t value $Zt]]]
    set Pp [to cpu [softmax [$t value $Zp]]]
    $t destroy
    set Lb [dict get $b Lb]
    set out {}
    set k 0
    foreach q $reqs {
        set len [expr {[llength [dict get $q toks]] + 1}]
        set root [expr {$k * $Lb + 2}]
        set first [expr {$root + 1}]
        set last [expr {$root + $len - 1}]
        set tags [tolist [rows $Pt $first $last]]
        set pr [slice [rows $Pp $first $last] * [list 2 [expr {$len + 1}]]]
        lappend out [dict create tags $tags parents [tolist $pr]]
        incr k
    }
    return $out
}

# ---------------------------------------------------------------------
# The model file: a header line (a Tcl dict) and the bytes. A matrix has
# one f32 scale for each row and a signed byte for each element; a
# vector is f32.

proc t2t::model::save {m} {
    set hdr [dict create V [dict get $m V] d [dict get $m d] h [dict get $m h] a [dict get $m a] \
        K [dict get $m K] parts {}]
    set body ""
    dict for {k v} [dict get $m p] {
        set v [to cpu $v]
        set sh [shape $v]
        if {[llength $sh] == 1} {
            append body [bytes $v]
            dict lappend hdr parts [list $k f32 $sh]
            continue
        }
        set mx [max [abs $v] -axis 1 -keepdims]
        set s [div [maximum $mx 1e-12] 127.0]
        set qi [cast [add [div $v $s] [mul [sign $v] 0.5]] i32]
        set qi [maximum [minimum $qi 127] -127]
        append body [bytes [reshape $s [lindex $sh 0]]] [binary format c* [flat $qi]]
        dict lappend hdr parts [list $k i8 $sh]
    }
    return "[list $hdr]\n$body"
}

proc t2t::model::load {data} {
    set nl [string first \n $data]
    set hdr [lindex [string range $data 0 $nl-1] 0]
    set pos [expr {$nl + 1}]
    set m [dict create V [dict get $hdr V] d [dict get $hdr d] h [dict get $hdr h] \
        a [dict get $hdr a] K [dict get $hdr K] p {}]
    foreach part [dict get $hdr parts] {
        lassign $part k type sh
        set n 1
        foreach x $sh {set n [expr {$n * $x}]}
        if {$type eq "f32"} {
            set v [raw f32 $sh [string range $data $pos [expr {$pos + 4*$n - 1}]]]
            incr pos [expr {4*$n}]
        } else {
            set r [lindex $sh 0]
            set s [raw f32 [list $r] [string range $data $pos [expr {$pos + 4*$r - 1}]]]
            incr pos [expr {4*$r}]
            set v [dequant [string range $data $pos [expr {$pos + $n - 1}]] $sh $s]
            incr pos $n
        }
        dict set m p $k $v
    }
    return $m
}
