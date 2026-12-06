# SPDX-License-Identifier: MIT
#
# The windows of the ztk examples as trees of the grammar of text to UI
# for complex windows, each with three descriptions written by hand.
# These windows are real: a person made them, and the generator did not.
# Each spec has the form of the specs of text2tree-hand.tcl. A spec gives the
# parts of the window that the grammar has: a widget of ztk with no kind
# in the grammar, such as a treeview, is not in the spec.

set t2t::ztkset {
signin {examples/signin.tcl}
{{label -t {{Welcome back}}} {label -t {{Sign in to continue to the build farm.}}} {entry -t {Email Password}} {button -t {Cancel {Sign in}}} {label -t Status}}
{
{a sign in card: a Welcome back heading, a label "Sign in to continue to the build farm.", email and password fields, Cancel and Sign in buttons, and a status label}
{welcome back title, subtitle 'Sign in to continue to the build farm.', Email + Password entries, buttons Cancel / Sign in, then a status label}
{make the sign in screen of the build farm: label Welcome back, label "Sign in to continue to the build farm.", an email field, a password field, a Cancel button and a Sign in button, and a status line}
}

settings {examples/settings.tcl}
{{label -t {{Printer settings}}} {label -t {{The changes apply at the next print.}}} {group -t Network {entry -t {Name Host Port}}} {group -t Hardware {entry -t {{Nozzle (mm)} {Bed (mm)} Serial}}} {label -t Status -p bottom} {button -t {Reset Save} -p {bottom right}}}
{
{printer settings: a title label Printer settings, a note "The changes apply at the next print.", a Network section with Name, Host and Port fields, a Hardware section with Nozzle (mm), Bed (mm) and Serial fields, a status label at the bottom and Reset and Save buttons at the bottom right}
{a window with labels "Printer settings" and "The changes apply at the next print.", then a group Network (name, host, port) and a group Hardware (Nozzle (mm), Bed (mm), serial), and at the bottom a Status label and Reset/Save buttons on the right}
{settings for a printer. heading Printer settings, subtitle The changes apply at the next print. Network box: Name, Host, Port. Hardware box: Nozzle (mm), Bed (mm), Serial. Bottom: a status label, then Reset and Save aligned right}
}

counter {examples/counter.tcl}
{{label -t Count} {button -t {{Add one}}} {checkbutton -t {{Count by ten}}}}
{
{a counter: a label for the count, an Add one button, and a Count by ten checkbox}
{label Count, button "Add one", checkbox "Count by ten"}
{make a little counter app with a count label, a button that says Add one and a switch labeled Count by ten}
}

demo {examples/demo.tcl}
{{label -t {{Hello from ztk}}} {entry -t Name} {button -t {Greet Count Quit}} {label -t Message}}
{
{a window with a title label Hello from ztk, a name field, Greet, Count and Quit buttons, and a message label}
{hello from ztk label, Name entry, three buttons Greet / Count / Quit, and a label for the message}
{demo app: label "Hello from ztk", a field for the name, buttons Greet, Count and Quit, and below them a message label}
}

log-dashboard {examples/usecases/log-dashboard/app.tcl}
{{label -t {{Log Dashboard}}} {label -t File} {label -t Rate} {canvas -t Chart} {entry -t Match} {button -t Pause} {text -p fill}}
{
{a log dashboard: a Log Dashboard title, a file label, a rate label, a chart canvas, a match field, a Pause button, and the log text filling the rest}
{Log Dashboard heading, labels File and Rate, a canvas for the chart, a Match entry with a Pause button, and a big text area for the lines that fills the window}
{make a log viewer window: title label Log Dashboard, file label, rate label, chart, a match filter field, Pause button, and a text widget that takes the rest of the space}
}

csv-window {examples/usecases/csv-window/csv-window.tcl}
{{label -t {{CSV Report}}} {label -t File} {label -t {{Drop a CSV file here}}} {label -t Summary} {canvas -p fill}}
{
{a CSV report window: a CSV Report title, a file label, a "Drop a CSV file here" label, a summary label, and a bar chart canvas filling the rest}
{title CSV Report, label File, label Drop a CSV file here, a Summary label and a canvas that expands}
{csv report: heading "CSV Report", the file name label, a drop label that says Drop a CSV file here, a summary label, and a chart filling the window}
}
}
