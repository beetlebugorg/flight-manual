# SPDX-License-Identifier: MIT
#
# The table of the search decoder, made by "text2ui.tcl prior": for each
# kind of token (the class of the word, its case, inside quotes), the
# log probability of each label in the train data, with add-one
# smoothing.

set t2u::search::prior {
    color/cap/ {F -6.531 K -6.531 T -0.009 C -6.531 S -6.531 B -6.531 R -6.531}
    color/cap/q {F -5.485 K -5.485 T -0.025 C -5.485 S -5.485 B -5.485 R -5.485}
    color/first/ {F -2.442 K -3.135 T -3.135 C -0.363 S -3.135 B -3.135 R -3.135}
    color/low/ {F -6.528 K -8.926 T -3.521 C -0.032 S -9.619 B -8.926 R -9.619}
    color/low/q {F -5.056 K -5.056 T -0.039 C -5.056 S -5.056 B -5.056 R -5.056}
    cue/cap/ {F -5.642 K -5.642 T -0.022 C -5.642 S -5.642 B -5.642 R -5.642}
    cue/cap/q {F -4.554 K -4.554 T -0.065 C -4.554 S -4.554 B -4.554 R -4.554}
    cue/first/ {F -0.003 K -7.471 T -7.471 C -7.471 S -7.471 B -7.471 R -7.471}
    cue/low/ {F -0.005 K -8.606 T -5.360 C -9.704 S -8.318 B -9.704 R -9.704}
    cue/low/q {F -3.611 K -3.611 T -0.177 C -3.611 S -3.611 B -3.611 R -3.611}
    kind/cap/ {F -5.969 K -5.969 T -0.015 C -5.969 S -5.969 B -5.969 R -5.969}
    kind/cap/q {F -5.063 K -5.063 T -0.039 C -5.063 S -5.063 B -5.063 R -5.063}
    kind/first/ {F -0.405 K -2.890 T -2.890 C -2.890 S -2.890 B -2.890 R -2.890}
    kind/low/ {F -1.639 K -0.217 T -8.238 C -9.537 S -9.943 B -10.636 R -10.636}
    kind/low/q {F -2.565 K -2.565 T -0.619 C -2.565 S -2.565 B -2.565 R -2.565}
    mark {F -0.000 K -9.589 T -9.589 C -9.589 S -9.589 B -9.589 R -9.589}
    none/cap/ {F -9.826 K -9.826 T -0.000 C -9.826 S -9.826 B -9.826 R -9.826}
    none/cap/q {F -8.706 K -8.706 T -0.001 C -8.706 S -8.706 B -8.706 R -8.706}
    none/first/ {F -0.001 K -9.809 T -7.730 C -9.809 S -9.809 B -9.809 R -9.809}
    none/low/ {F -0.253 K -7.710 T -2.174 C -7.805 S -9.192 B -8.316 R -2.220}
    none/low/q {F -8.631 K -8.631 T -0.001 C -8.631 S -8.631 B -8.631 R -8.631}
    punct/low/ {F -0.001 K -8.800 T -8.800 C -8.800 S -8.800 B -8.800 R -8.800}
    rel/cap/ {F -6.180 K -6.180 T -0.013 C -6.180 S -6.180 B -6.180 R -6.180}
    rel/cap/q {F -5.147 K -5.147 T -0.036 C -5.147 S -5.147 B -5.147 R -5.147}
    rel/first/ {F -0.788 K -2.398 T -2.398 C -2.398 S -2.398 B -2.398 R -2.398}
    rel/low/ {F -1.660 K -8.111 T -4.944 C -9.497 S -9.497 B -9.497 R -0.220}
    rel/low/q {F -3.584 K -3.584 T -0.182 C -3.584 S -3.584 B -3.584 R -3.584}
    size/cap/ {F -5.153 K -5.153 T -0.035 C -5.153 S -5.153 B -5.153 R -5.153}
    size/cap/q {F -4.159 K -4.159 T -0.098 C -4.159 S -4.159 B -4.159 R -4.159}
    size/first/ {F -2.526 K -3.219 T -3.219 C -3.219 S -0.329 B -3.219 R -3.219}
    size/low/ {F -8.005 K -7.599 T -6.906 C -8.698 S -0.002 B -8.698 R -8.698}
    size/low/q {F -2.079 K -2.079 T -1.386 C -2.079 S -2.079 B -2.079 R -2.079}
    weight/cap/ {F -4.605 K -4.605 T -0.062 C -4.605 S -4.605 B -4.605 R -4.605}
    weight/cap/q {F -3.638 K -3.638 T -0.172 C -3.638 S -3.638 B -3.638 R -3.638}
    weight/first/ {F -0.788 K -2.398 T -2.398 C -2.398 S -2.398 B -2.398 R -2.398}
    weight/low/ {F -7.130 K -8.228 T -8.228 C -8.228 S -8.228 B -0.002 R -8.228}
}

# The filler words of the train requests.
set t2u::search::fillers {{"} , . a about also an and away background can color colored dialog draw font for form has have hmm how i i'd if in make me mkae mke ned need one painted place please put render size some thank thanks then thta want well wih wiht window wit with written wth wtih you}
