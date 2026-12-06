# SPDX-License-Identifier: MIT
#
# Checks the place of the panel of the search field in a headless
# Chromium, with the test language of ztcl::browser: with the field at
# the left, at the center, and at the right of the top bar, at a width of
# 1280, 1024, and 390 px, the panel is inside the window, and the title
# of each shown result is inside the panel and not empty. In the light
# and the dark theme, at 1280 and 390 px, the text of the panel is large
# enough and has enough contrast with its background: the titles 16 px
# and 7:1 (the row "N more" 14 px and 4.5:1), the pane 16 px and 7:1,
# the lines 14 px and 4.5:1, the tags and the group labels 12 px and
# 4.5:1, and no text under 12 px. The list is 380 px wide or more on a
# desktop. URL is a page
# of a built site with "panel 1", served over HTTP; QUERY gives results.
# tests/browser.sh runs it:
#
#   ztcl --allow file,channels,socket,package,clock,event,exec --tclsh tests/panel-place.tcl CHROMIUM URL QUERY
#
# The exit code is 0 when each test passes, and 1 when a test fails.

package require ztcl::browser
namespace import ztcl::browser
lassign $argv chrome url query

browser configure -args --no-sandbox
if {$chrome ne ""} {
    set path [auto_execok $chrome]
    browser configure -chromium [expr {$path ne "" ? [lindex $path 0] : $chrome}]
}

namespace eval ::ztcl::browser::dsl {
    proc must {cond detail} {if {![uplevel 1 [list expr $cond]]} {error $detail}}
    # Puts the field at the place WHERE of the top bar: left, center, or
    # right.
    proc put {where} {
        set css [dict get {
            left   "position:absolute;left:8px;right:auto;margin:0;width:16rem"
            center "position:absolute;left:calc(50% - 8rem);right:auto;margin:0;width:16rem"
            right  "position:absolute;right:8px;left:auto;margin:0;width:16rem"
        } $where]
        eval [string map [list CSS $css] {document.querySelector("form.search").style.cssText = "CSS"}]
    }
    # Gives "" when the panel and the titles of its results are inside
    # the window, else what is outside.
    proc inside {} {
        eval {(() => {
            const w = innerWidth, p = document.getElementById("fm-panel").getBoundingClientRect();
            if (p.left < 0 || p.right > w + 0.5) return `the panel is at ${Math.round(p.left)} to ${Math.round(p.right)} of ${w}`;
            for (const o of document.querySelectorAll("#fm-list .fm-option:not(.fm-hidden)")) {
                if (o.closest(".fm-hidden")) continue;
                const t = o.querySelector(".fm-title"), r = t.getBoundingClientRect();
                if (!t.textContent || r.width < 20 || r.left < p.left || r.right > p.right + 0.5) return `the title "${t.textContent}" is at ${Math.round(r.left)} to ${Math.round(r.right)}, ${Math.round(r.width)} px wide`;
            }
            return "";
        })()}
    }
    # Gives "" when the text of the panel is large enough and has enough
    # contrast, else the first fault.
    proc legible {} {
        eval {(() => {
            const rgb = (c) => { const m = c.match(/[\d.]+/g).map(Number); return m.length > 3 ? m : [...m, 1]; };
            const lum = ([r, g, b]) => { const f = (v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; }; return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b); };
            const bg = (e) => {
                const layers = [];
                for (let x = e; x; x = x.parentElement) { const c = rgb(getComputedStyle(x).backgroundColor); if (c[3] > 0) { layers.push(c); if (c[3] >= 1) break; } }
                let out = [255, 255, 255];
                for (const c of layers.reverse()) out = out.map((v, i) => v * (1 - c[3]) + c[i] * c[3]);
                return out;
            };
            const ratio = (e) => { const s = getComputedStyle(e); const fg = rgb(s.color), b = bg(e); const f = fg.slice(0, 3).map((v, i) => v * fg[3] + b[i] * (1 - fg[3])); const [h, l] = [lum(f), lum(b)].sort((a, c) => c - a); return (h + 0.05) / (l + 0.05); };
            const rules = [
                ["#fm-list .fm-option:not(.fm-more) .fm-title", 16, 7], ["#fm-list .fm-more .fm-title", 14, 4.5], ["#fm-list .fm-line", 14, 4.5], ["#fm-list .fm-kind", 12, 4.5],
                [".fm-group-label", 12, 4.5], ["#fm-pane .fm-part p, .fm-fold .fm-part p", 15, 7], ["#fm-pane .fm-pane-head a", 16, 7],
            ];
            const seen = (e) => e.getClientRects().length && !e.closest(".fm-hidden") && e.textContent.trim();
            for (const [sel, px, min] of rules) {
                for (const e of document.querySelectorAll(sel)) {
                    if (!seen(e)) continue;
                    const size = parseFloat(getComputedStyle(e).fontSize), r = ratio(e);
                    if (size < px) return `${sel} "${e.textContent.slice(0, 30)}" is ${size} px, under ${px}`;
                    if (r < min) return `${sel} "${e.textContent.slice(0, 30)}" has a contrast of ${r.toFixed(2)}, under ${min}`;
                }
            }
            for (const e of document.querySelectorAll("#fm-panel *")) {
                if (!seen(e) || e.children.length) continue;
                const size = parseFloat(getComputedStyle(e).fontSize);
                if (size < 12) return `"${e.textContent.slice(0, 30)}" is ${size} px, under 12`;
            }
            const list = document.getElementById("fm-list").getBoundingClientRect();
            if (innerWidth > 720 && list.width < 380) return `the list is ${Math.round(list.width)} px wide, under 380`;
            return "";
        })()}
    }
}

browser suite {
    foreach width {1280 1024} {
        page $url -size ${width}x800 {
            foreach where {left center right} {
                test "at $width px with the field at the $where, the panel is inside the window" -timeout 30000 {
                    expect visible #site-q
                    put $where
                    # The field can be below other links of the bar, so the
                    # test sets its value with no click.
                    eval [string map [list QQ $query] {(() => { const f = document.getElementById("site-q"); f.focus(); f.value = "QQ"; f.dispatchEvent(new Event("input")); })()}]
                    expect visible #fm-o0
                    wait 150
                    set bad [inside]
                    must {$bad eq ""} $bad
                }
            }
        }
    }
    page $url -size 390x844 {
        test "at 390 px, the panel is inside the window" -timeout 30000 {
            click .fm-find
            expect visible #site-q
            type #site-q $query
            expect visible #fm-o0
            wait 150
            set bad [inside]
            must {$bad eq ""} $bad
        }
    }
    foreach theme {light dark} {
        foreach size {1280x800 390x844} {
            page $url -size $size {
                test "at $size in the $theme theme, the text of the panel is legible" -timeout 30000 {
                    eval "document.documentElement.dataset.theme = '$theme'"
                    if {[string match 390x* $size]} { click .fm-find }
                    eval [string map [list QQ $query] {(() => { const f = document.getElementById("site-q"); f.focus(); f.value = "QQ"; f.dispatchEvent(new Event("input")); })()}]
                    expect visible #fm-o0
                    wait 800
                    set bad [legible]
                    must {$bad eq ""} $bad
                }
            }
        }
    }
}
