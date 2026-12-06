# SPDX-License-Identifier: MIT
#
# The table of the search decoder, made by "text2ui.tcl prior": for each
# kind of token (the class of the word, its case, inside quotes), the
# log probability of each label in the train data, with add-one
# smoothing.

set t2u::search::prior {
    color/cap/ {F -6.801 K -6.801 T -0.007 C -6.801 S -6.801 B -6.801 R -6.801}
    color/cap/q {F -5.642 K -5.642 T -0.022 C -5.642 S -5.642 B -5.642 R -5.642}
    color/low/ {F -6.790 K -9.623 T -3.356 C -0.037 S -9.623 B -8.524 R -9.623}
    color/low/q {F -5.268 K -5.268 T -0.031 C -5.268 S -5.268 B -5.268 R -5.268}
    cue/cap/ {F -5.820 K -5.820 T -0.018 C -5.820 S -5.820 B -5.820 R -5.820}
    cue/cap/q {F -4.844 K -4.844 T -0.048 C -4.844 S -4.844 B -4.844 R -4.844}
    cue/first/ {F -0.003 K -7.485 T -7.485 C -7.485 S -7.485 B -7.485 R -7.485}
    cue/low/ {F -0.007 K -9.139 T -4.973 C -9.833 S -9.833 B -9.139 R -9.833}
    cue/low/q {F -3.555 K -3.555 T -0.188 C -3.555 S -3.555 B -3.555 R -3.555}
    kind/cap/ {F -6.301 K -6.301 T -0.011 C -6.301 S -6.301 B -6.301 R -6.301}
    kind/cap/q {F -5.293 K -5.293 T -0.031 C -5.293 S -5.293 B -5.293 R -5.293}
    kind/first/ {F -0.379 K -2.944 T -2.944 C -2.944 S -2.944 B -2.944 R -2.944}
    kind/low/ {F -1.672 K -0.209 T -7.735 C -10.625 S -9.527 B -10.625 R -10.625}
    kind/low/q {F -2.485 K -2.485 T -0.693 C -2.485 S -2.485 B -2.485 R -2.485}
    mark {F -0.000 K -9.581 T -9.581 C -9.581 S -9.581 B -9.581 R -9.581}
    none/cap/ {F -9.870 K -9.870 T -0.000 C -9.870 S -9.870 B -9.870 R -9.870}
    none/cap/q {F -8.760 K -8.760 T -0.001 C -8.760 S -8.760 B -8.760 R -8.760}
    none/first/ {F -0.001 K -9.809 T -7.412 C -9.809 S -9.809 B -9.809 R -9.809}
    none/low/ {F -0.207 K -8.243 T -2.622 C -8.380 S -9.827 B -9.016 R -2.178}
    none/low/q {F -8.185 K -8.185 T -0.002 C -8.185 S -8.185 B -8.185 R -8.185}
    punct/low/ {F -0.001 K -8.865 T -8.865 C -8.865 S -8.865 B -8.865 R -8.865}
    rel/cap/ {F -6.449 K -6.449 T -0.010 C -6.449 S -6.449 B -6.449 R -6.449}
    rel/cap/q {F -5.220 K -5.220 T -0.033 C -5.220 S -5.220 B -5.220 R -5.220}
    rel/first/ {F -0.619 K -2.565 T -2.565 C -2.565 S -2.565 B -2.565 R -2.565}
    rel/low/ {F -1.731 K -9.572 T -5.008 C -9.572 S -9.572 B -9.572 R -0.203}
    rel/low/q {F -3.829 K -3.829 T -0.140 C -3.829 S -3.829 B -3.829 R -3.829}
    size/cap/ {F -5.455 K -5.455 T -0.026 C -5.455 S -5.455 B -5.455 R -5.455}
    size/cap/q {F -4.290 K -4.290 T -0.086 C -4.290 S -4.290 B -4.290 R -4.290}
    size/low/ {F -7.145 K -7.838 T -6.739 C -7.838 S -0.003 B -8.531 R -8.531}
    weight/cap/ {F -4.644 K -4.644 T -0.059 C -4.644 S -4.644 B -4.644 R -4.644}
    weight/cap/q {F -4.025 K -4.025 T -0.113 C -4.025 S -4.025 B -4.025 R -4.025}
    weight/first/ {F -0.693 K -2.485 T -2.485 C -2.485 S -2.485 B -2.485 R -2.485}
    weight/low/ {F -7.117 K -8.215 T -8.215 C -8.215 S -8.215 B -0.002 R -8.215}
    weight/low/q {F -2.079 K -2.079 T -1.386 C -2.079 S -2.079 B -2.079 R -2.079}
}
