# SPDX-License-Identifier: MIT
#
# The contrast of the colors of a style sheet, with no access to the
# host. `themes` reads the custom properties with a color value (#rgb or
# #rrggbb) of each block :root, and of each block :root in
# @media (prefers-color-scheme: dark). A later block overrides an earlier
# one, and the dark theme has the colors of the light theme that it does
# not change. `check` measures each pair of
# `pairs` in each theme with the contrast ratio of WCAG 2.2: text needs
# 4.5 to 1, and a line of a control or of the focus needs 3 to 1. A pair
# with a property that the sheet does not have is skipped.

namespace eval fm::contrast {
    # The foreground, the background, and the least ratio of each pair.
    variable pairs {
        text bg 4.5   muted bg 4.5   link bg 4.5
        code-text code-bg 4.5   link code-bg 4.5   muted code-bg 4.5   text code-bg 4.5
        tok-c code-bg 4.5   tok-s code-bg 4.5   tok-k code-bg 4.5
        tok-n code-bg 4.5   tok-v code-bg 4.5   tok-p code-bg 4.5
        tok-f code-bg 4.5   tok-t code-bg 4.5   tok-a code-bg 4.5   tok-d code-bg 4.5
        text note-bg 4.5   link note-bg 4.5   text warn-bg 4.5   link warn-bg 4.5
        focus bg 3   note-line bg 3   warn-line bg 3
    }
}

# The custom properties with a color in the body of a CSS block.
proc fm::contrast::colors {block} {
    set out {}
    foreach {- name value} [regexp -all -inline -- {--([A-Za-z0-9-]+)\s*:\s*(#[0-9A-Fa-f]{3,6})\s*;} $block] {
        dict set out $name [string tolower $value]
    }
    return $out
}

proc fm::contrast::themes {css} {
    regsub -all {/\*.*?\*/} $css "" css
    set light {}
    set dark {}
    # \x7b and \x7d are the braces of a block.
    set re {(@media\s*\(prefers-color-scheme: dark\)\s*\x7b\s*)?:root([^\s\x7b,]*)\s*\x7b([^\x7d]*)\x7d}
    foreach {- in sel block} [regexp -all -inline $re $css] {
        if {$in ne ""} {
            set dark [dict merge $dark [colors $block]]
        } elseif {$sel eq ""} {
            set light [dict merge $light [colors $block]]
        }
    }
    set out [dict create light $light]
    if {[dict size $dark]} { dict set out dark [dict merge $light $dark] }
    return $out
}

# The relative luminance of a color #rgb or #rrggbb.
proc fm::contrast::luminance {hex} {
    set hex [string range $hex 1 end]
    if {[string length $hex] == 3} { regsub -all {(.)} $hex {\1\1} hex }
    set sum 0.0
    foreach weight {0.2126 0.7152 0.0722} i {0 2 4} {
        set c [expr {[scan [string range $hex $i [expr {$i + 1}]] %x] / 255.0}]
        set c [expr {$c <= 0.04045 ? $c / 12.92 : pow(($c + 0.055) / 1.055, 2.4)}]
        set sum [expr {$sum + $weight * $c}]
    }
    return $sum
}

proc fm::contrast::ratio {a b} {
    set la [luminance $a]
    set lb [luminance $b]
    if {$la < $lb} { lassign [list $la $lb] lb la }
    return [expr {($la + 0.05) / ($lb + 0.05)}]
}

# Each pair of each theme: a list of the theme, the foreground, the
# background, the ratio with two decimals, the least ratio, and ok or low.
proc fm::contrast::check {css} {
    variable pairs
    set out {}
    dict for {theme colors} [themes $css] {
        foreach {fg bg min} $pairs {
            if {![dict exists $colors $fg] || ![dict exists $colors $bg]} { continue }
            set r [ratio [dict get $colors $fg] [dict get $colors $bg]]
            lappend out [list $theme $fg $bg [format %.2f $r] $min [expr {$r >= $min ? "ok" : "low"}]]
        }
    }
    return $out
}

# The size in px of the font of the rule `.code-label` (the title of a
# code block) of a style sheet, with 16 px for 1rem, or "" when the sheet
# has no such rule or size.
proc fm::contrast::labelsize {css} {
    if {![regexp {(?:^|\n)\.code-label\s*\{([^\}]*)\}} $css -> body]} { return "" }
    if {![regexp {font-size:\s*([0-9.]+)(rem|px)} $body -> n unit]} { return "" }
    return [expr {$unit eq "rem" ? $n * 16 : $n}]
}

# The messages of a title of a code block with a font under 12 px.
proc fm::contrast::labelfaults {css where} {
    set px [labelsize $css]
    if {$px ne "" && $px < 12} {
        return [list "$where: .code-label has a font of $px px: must be 12 px or more"]
    }
    return {}
}
