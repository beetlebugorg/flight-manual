# SPDX-License-Identifier: MIT
#
# Checks a release in a browser before the tag (issue 15). It puts the
# files of the release in a clean folder: the tree of the commit
# (git archive), and the program of the archive for x86_64 Linux. Then
# it runs the program of the archive: its version must be the version of
# lib/cli.tcl and of the first version section of CHANGELOG.md. Last, it runs
# tests/browser.sh in the clean folder with that program, which builds
# the docs site and checks it in a headless Chromium.
#
# With no -archive, it builds the archive from the tree as
# .github/workflows/release.yml does for x86_64 Linux, with the ztcl of
# the PATH. With -archive, it checks that file, such as the archive of a
# run of release.yml.
#
#   ztcl --allow file,channels,exec --tclsh tools/release-check.tcl \
#       ?-archive FILE? ?-chromium PATH? ?-commit REF? ?-dir DIR? ?-keep?
#
# The script needs a ztcl newer than 1.0.0-beta.3 on the PATH, such as
# the ztcl of .github/actions/setup-ztcl. The ztcl 1.0.0-beta.3 of
# Homebrew has no env(PATH), so the script cannot find ztcl and
# Chromium, and it stops with an error that says so.
#
# DIR is build/release-check by default. The script removes it at the
# start, and at the end with no -keep. The exit code is 1 on a fault.

set root [file normalize [file join [file dirname [info script]] ..]]
set opts [dict create -archive "" -chromium "" -commit HEAD -dir [file join $root build release-check] -keep 0]
for {set i 0} {$i < [llength $argv]} {incr i} {
    set a [lindex $argv $i]
    switch -- $a {
        -keep { dict set opts -keep 1 }
        -archive - -chromium - -commit - -dir {
            if {$i + 1 >= [llength $argv]} {
                puts stderr "release-check: $a needs a value"
                exit 2
            }
            dict set opts $a [lindex $argv [incr i]]
        }
        default {
            puts stderr "usage: release-check.tcl ?-archive FILE? ?-chromium PATH? ?-commit REF? ?-dir DIR? ?-keep?"
            exit 2
        }
    }
}

proc step {text} { puts "release-check: $text" }
proc fail {text} {
    puts stderr "release-check: $text"
    exit 1
}
if {![info exists ::env(PATH)]} {
    fail "this ztcl has no env(PATH): run the check with a ztcl newer than 1.0.0-beta.3, such as the ztcl of .github/actions/setup-ztcl"
}
# Runs a command in the folder dir, with its output on the terminal.
proc run {dir args} {
    set here [pwd]
    cd $dir
    set code [catch {exec {*}$args >@ stdout 2>@ stderr} err]
    cd $here
    if {$code} { fail "[lindex $args 0]: $err" }
}

set dir [file normalize [dict get $opts -dir]]
file delete -force $dir
set src [file join $dir src]
file mkdir $src

step "the tree of [dict get $opts -commit] in $src"
exec git -C $root archive --format=tar -o [file join $dir src.tar] [dict get $opts -commit]
run $src tar -xf [file join $dir src.tar]
file delete [file join $dir src.tar]

# The version of lib/cli.tcl and the first version section of CHANGELOG.md,
# `## vVERSION (YYYY-MM-DD)` after `## Unreleased`.
set f [open [file join $src lib cli.tcl]]
set cli [read $f]
close $f
if {![regexp -line {^\s*variable version (\S+)$} $cli -> version]} { fail "lib/cli.tcl has no version" }
set f [open [file join $src CHANGELOG.md]]
set log [read $f]
close $f
set head ""
if {![regexp -line {^## (v\S*)(?: \(\d{4}-\d\d-\d\d\))?$} $log -> head] || $head ne "v$version"} {
    fail "the first version section of CHANGELOG.md is \"$head\", and the version is $version"
}
step "version $version"

set name flight-manual-$version-x86_64-linux
set archive [dict get $opts -archive]
if {$archive eq ""} {
    step "build the archive $name.tar.gz"
    run $src ztcl build
    set pack [file join $dir pack $name]
    file mkdir [file join $pack licenses]
    foreach p {build/flight-manual LICENSE README.md CHANGELOG.md} {
        file copy [file join $src $p] $pack
    }
    set ztcl [lindex [auto_execok ztcl] 0]
    foreach p [glob -nocomplain [file join [file dirname $ztcl] licenses *]] {
        file copy $p [file join $pack licenses]
    }
    set archive [file join $dir $name.tar.gz]
    run [file join $dir pack] tar -czf $archive $name
    file delete -force [file join $dir pack]
}
set archive [file normalize $archive]
if {![file isfile $archive]} { fail "no archive $archive" }

step "install $archive"
set bin [file join $dir bin]
file mkdir $bin
run $bin tar -xzf $archive
set prog [file join $bin $name flight-manual]
if {![file executable $prog]} { fail "the archive has no $name/flight-manual" }
set out [exec $prog version]
if {$out ne "flight-manual $version"} { fail "the program prints \"$out\": the version must be $version" }
step $out

# tests/browser.sh builds the docs site with the program of the archive,
# serves it, and checks it in Chromium.
step "tests/browser.sh with the program of the archive"
set chromium [dict get $opts -chromium]
if {$chromium eq ""} {
    foreach c {google-chrome chromium} {
        set p [auto_execok $c]
        if {$p ne ""} {
            set chromium [lindex $p 0]
            break
        }
    }
}
if {$chromium eq ""} { fail "no Chromium: give -chromium PATH" }
run $src sh tests/browser.sh $chromium $prog

if {![dict get $opts -keep]} { file delete -force $dir }
step "ready to tag v$version"
