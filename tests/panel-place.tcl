# SPDX-License-Identifier: MIT
#
# Checks the place of the panel of the search field in a headless
# Chromium, with the test language of ztcl::browser: with the field at
# the left, at the center, and at the right of the top bar, at a width of
# 1280, 1024, and 390 px, the panel is inside the window, and the title
# of each shown result is inside the panel and not empty. URL is a page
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
}
