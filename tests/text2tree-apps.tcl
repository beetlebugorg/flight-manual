# SPDX-License-Identifier: MIT
#
# The eval apps of text to UI: six real applications, each as a whole
# window and as 3 to 6 panels. These are frozen eval apps. They are
# never train data: no generator, no corpus, and no fix may read them,
# and no failure here may lead to a rule for one of them.
#
# Dark Alley is the goal app. vector and spreadsheet are the windows of
# examples/vector.tcl and examples/spreadsheet.tcl of ztk: they are held
# out, and the test text2tree-21 checks that the pools of the generator
# do not have their texts. The file manager, the mail reader, and the
# settings dialog are made by hand, as extra dev checks.
#
# An entry is: NAME {PROMPT} {SPEC} {PANELS}. PANELS is a list of
# PANELNAME {PROMPT} {SPEC}. A spec has the form of text2tree-hand.tcl:
#   KIND ?-t TEXTS? ?-n COUNT? ?-p PLACE? ?-o OPTIONS? ?CHILD ...?
# A callback in -o is a bare proc name.

namespace eval t2t {}

# Notes on dark-alley, from ui/ of the Dark Alley repo. The grammar has
# no treeview, so a table is a listbox. It has no canvas drawing, so a
# chart, a meter, and a sparkline are a canvas or a progressbar. The nav
# is a listbox. A clickable tile is a button. The status line is a row
# of labels. A detail pane is a split. A comment cannot stay inside the
# list, so the notes are here.

set t2t::apps {

dark-alley
{a system monitor. toolbar on top with the host name, a search button, a Live status, Pause and Theme buttons. a list of views on the left: Overview, Processes, CPU, Memory, Disks, Network, GPU, Sensors. in the middle back and forward buttons, a filter box, and a table of processes with a scroll bar, then a row of key hints. a timeline slider at the bottom and a status line with the source and the interval}
{{window -t {Dark Alley}
    {toolbar {label -t {Host}} {button -t Search -o {-command openPalette}} {label -t Live} {button -t {Pause Theme} -p right -o {-command togglePause}}}
    {split -p fill
        {listbox -p left -o {-values {Overview Processes CPU Memory Disks Network GPU Sensors}}}
        {col {row {button -t {Back Forward}} {entry -t Filter -p fill}}
             {listbox -p fill -o {-selectmode browse}}
             {row {label -t {{/ filter} {t tree} {Enter open} {k end process}}}}}}
    {scale -t Timeline}
    {row {label -t {Source Interval}}}}}
{
frame
{a window frame with a toolbar with the host name, a search button, a status and Pause and Theme buttons at the right, a list of views on the left, back and forward buttons and a filter box, and a big content area, and a timeline slider at the bottom}
{{toolbar {label -t Host} {button -t Search} {label -t Live} {button -t {Pause Theme} -p right}} {listbox -p left} {row {button -t {Back Forward}} {entry -t Filter -p fill}} {canvas -p fill} {scale -t Timeline}}
overview
{an overview page with six small tiles for CPU, Memory, Disk, Network, GPU and Power, each with a title, a big value and a little chart. below a table of the top five processes and two charts for the last minute}
{{row {group -t CPU {label -t Value} {canvas}} {group -t Memory {label -t Value} {canvas}} {group -t Disk {label -t Value} {canvas}}} {row {group -t Network {label -t Value} {canvas}} {group -t GPU {label -t Value} {canvas}} {group -t Power {label -t Value} {canvas}}} {listbox -n 1} {row {canvas -n 2}}}
processes
{a process list. a table with columns PID, Name, CPU, Memory, Threads and Trend, click a header to sort, a scroll bar on the right. at the bottom hints for the keys: / filter, t tree, Enter open, k end process}
{{listbox -p fill -o {-selectmode browse -yscrollcommand setScroll}} {row {label -t {{/ filter} {t tree} {Enter open} {k end process}}}}}
cpu
{a CPU page with two boxes, Performance cores and Efficiency cores. each box has a meter with a label and a percent for each core. above them the frequency and the load}
{{row {label -t {Frequency Load}}} {row {group -t {{Performance cores}} {progressbar -t {{P core 0} {P core 1} {P core 2} {P core 3}}}} {group -t {{Efficiency cores}} {progressbar -t {{E core 0} {E core 1} {E core 2} {E core 3}}}}}}
linux-tab
{a Linux tab with a tree of cgroups with columns CPU, Memory and Procs, a table of units with State, CPU and Memory, and three meters for the pressure of CPU, memory and I/O}
{{split {listbox -o {-selectmode browse}} {listbox}} {group -t Pressure {progressbar -t {CPU Memory {I/O}}}}}
confirm
{a box that asks "End process 4120?" with the process name, and the buttons End process and Cancel at the bottom right}
{{label -t {{End process 4120?} Name}} {buttons -p {bottom right} {button -t {{End process}} -o {-command endProcess}} {button -t Cancel -o {-command closeBox}}}}
}

vector
{a vector drawing app. menus File with Save, Load and Export SVG, Edit with Undo, Redo and Delete, Arrange with Raise, Lower, Group and Ungroup. on the left a column of tool buttons Select, Rectangle, Ellipse, Line, Polyline, Polygon, Freehand and Text, then Undo and Redo buttons and a Layers list. a big drawing canvas in the middle. a properties panel on the right with Fill and Stroke fields, Width and Opacity sliders, Raise, Lower, Group and Ungroup buttons and a Snap to grid checkbox. a console at the bottom with an output area and a command entry}
{{window -t Vector
    {menubar {menu -t File {item -t {Save Load {Export SVG}}}} {menu -t Edit {item -t {Undo Redo Delete}}} {menu -t Arrange {item -t {Raise Lower Group Ungroup}}}}
    {col -p left {radiobutton -t {Select Rectangle Ellipse Line Polyline Polygon Freehand Text} -o {-indicatoron 0}} {button -t {Undo Redo}} {label -t Layers} {listbox -p fill -o {-selectmode extended}}}
    {canvas -p fill}
    {col -p right {label -t Properties} {entry -t {Fill Stroke}} {scale -t {Width Opacity}} {button -t {Raise Lower Group Ungroup}} {checkbutton -t {{Snap to grid}}}}
    {col -p bottom {text -o {-height 3}} {entry -t Command}}}}
{
menus
{menus File with Save, Load and Export SVG, Edit with Undo, Redo and Delete, Arrange with Raise, Lower, Group and Ungroup}
{{menubar {menu -t File {item -t {Save Load {Export SVG}}}} {menu -t Edit {item -t {Undo Redo Delete}}} {menu -t Arrange {item -t {Raise Lower Group Ungroup}}}}}
tools
{a column of tool buttons on the left: Select, Rectangle, Ellipse, Line, Polyline, Polygon, Freehand and Text, then Undo and Redo buttons, a Layers label and a list of layers that takes the rest}
{{col -p left {radiobutton -t {Select Rectangle Ellipse Line Polyline Polygon Freehand Text} -o {-indicatoron 0}} {button -t {Undo Redo}} {label -t Layers} {listbox -p fill}}}
properties
{a properties panel with a Properties title, Fill and Stroke entries, Width and Opacity sliders, Raise and Lower buttons, Group and Ungroup buttons and a Snap to grid checkbox}
{{label -t Properties} {entry -t {Fill Stroke}} {scale -t {Width Opacity}} {button -t {Raise Lower}} {button -t {Group Ungroup}} {checkbutton -t {{Snap to grid}}}}
console
{a console at the bottom: a small read only output text and under it a command entry}
{{col -p bottom {text -o {-state disabled}} {entry -t Command}}}
}

spreadsheet
{a spreadsheet. menus File with Load CSV and Save CSV, Edit with Undo, Copy and Paste, Format with General, Fixed, Thousands and Percent. at the top a formula bar: a cell name label A1 and a formula entry that fills the width. under it a toolbar with Undo, Copy and Paste buttons, format radio buttons General, Fixed, Thousands and Percent, and Load CSV and Save CSV buttons on the right. a notebook with one tab Sheet 1 with a big grid canvas. a status label at the bottom}
{{window -t Spreadsheet
    {menubar {menu -t File {item -t {{Load CSV} {Save CSV}}}} {menu -t Edit {item -t {Undo Copy Paste}}} {menu -t Format {item -t {General Fixed Thousands Percent}}}}
    {row -p top {label -t A1} {entry -t Formula -p fill}}
    {toolbar {button -t {Undo Copy Paste}} {radiobutton -t {General Fixed Thousands Percent}} {button -t {{Load CSV} {Save CSV}} -p right}}
    {tabs -p fill {tab -t {{Sheet 1}} {canvas -p fill}}}
    {label -t Status -p bottom}}}
{
formula-bar
{a formula bar: a label with the cell name A1 and an entry for the formula that fills the rest}
{{row {label -t A1} {entry -t Formula -p fill}}}
toolbar
{a toolbar with Undo, Copy and Paste, four format radio buttons General, Fixed, Thousands and Percent, and Load CSV and Save CSV on the right}
{{toolbar {button -t {Undo Copy Paste}} {radiobutton -t {General Fixed Thousands Percent}} {button -t {{Load CSV} {Save CSV}} -p right}}}
sheet
{a notebook with a tab Sheet 1 that holds a big canvas for the grid}
{{tabs {tab -t {{Sheet 1}} {canvas -p fill}}}}
menus
{menus File with Load CSV and Save CSV, Edit with Undo, Copy and Paste, and Format with General, Fixed, Thousands and Percent}
{{menubar {menu -t File {item -t {{Load CSV} {Save CSV}}}} {menu -t Edit {item -t {Undo Copy Paste}}} {menu -t Format {item -t {General Fixed Thousands Percent}}}}}
}

file-manager
{a file manager. menus File, Edit, View and Help. a toolbar with Back, Up, New folder, Delete and a search box on the right. a tree of folders on the left, a list of files in the middle and a preview on the right with the file name and a picture. a status bar at the bottom with the item count and the free space}
{{window -t {File Manager}
    {menubar {menu -t File {item -t {New folder}} {item -t Open} {separator} {item -t Quit}} {menu -t Edit {item -t Copy} {item -t Paste} {item -t Delete}} {menu -t View {item -t {Show hidden}}} {menu -t Help {item -t About}}}
    {toolbar {button -t {Back Up {New folder} Delete}} {entry -t Search -p right}}
    {split -p fill {listbox -p left} {listbox -p fill} {col -p right {label -t {File name}} {canvas -p fill}}}
    {row {label -t {{12 items} {40 GB free}}}}}}
{
folders-and-files
{a tree of folders on the left and a list of files next to it}
{{split {listbox -p left} {listbox -p fill}}}
toolbar
{a toolbar with Back, Up, New folder and Delete buttons and a search box on the right}
{{toolbar {button -t {Back Up {New folder} Delete}} {entry -t Search -p right}}}
preview
{a preview pane with the file name at the top, a picture, and below it the size, the type and the date modified}
{{col {label -t {{File name}}} {canvas -p fill} {form {label -t {Size Type Modified}}}}}
menus
{menus File with New folder, Open and Quit, Edit with Copy, Paste and Delete, View with Show hidden, Help with About}
{{menubar {menu -t File {item -t {{New folder} Open Quit}}} {menu -t Edit {item -t {Copy Paste Delete}}} {menu -t View {item -t {{Show hidden}}}} {menu -t Help {item -t About}}}}
status
{a status bar at the bottom that says how many items there are and the free space}
{{row -p bottom {label -t {{12 items} {40 GB free}}}}}
}

mail-reader
{a mail reader with three panes. folders on the left: Inbox, Drafts, Sent, Trash. in the middle a list of messages with a search box on top. on the right the message: From, To and Subject labels and the body text. a toolbar with New, Reply, Forward and Delete. menus File, Message and Help}
{{window -t Mail
    {menubar {menu -t File {item -t {New message}} {item -t Quit}} {menu -t Message {item -t Reply} {item -t Forward} {item -t Delete}} {menu -t Help {item -t About}}}
    {toolbar {button -t {New Reply Forward Delete}}}
    {split -p fill {listbox -p left -o {-values {Inbox Drafts Sent Trash}}} {col {entry -t Search} {listbox -p fill}} {col {form {label -t {From To Subject}}} {text -p fill}}}}}
{
folders
{a list of folders on the left: Inbox, Drafts, Sent, Trash}
{{listbox -p left -o {-values {Inbox Drafts Sent Trash}}}}
message-list
{a search box at the top and under it the list of messages}
{{entry -t Search} {listbox -p fill}}
message-view
{the message: From, To and Subject labels and a big text area for the body}
{{form {label -t {From To Subject}}} {text -p fill}}
toolbar
{a toolbar with New, Reply, Forward and Delete buttons and a search box at the right}
{{toolbar {button -t {New Reply Forward Delete}} {entry -t Search -p right}}}
compose
{a compose window with To, Cc and Subject fields, a big text area and Send and Discard buttons at the bottom right}
{{window -t Compose {form {entry -t {To Cc Subject}}} {text -p fill} {buttons -p {bottom right} {button -t Send -o {-command send}} {button -t Discard}}}}
}

settings-dialog
{a settings dialog with tabs General, Appearance, Network and Privacy. General has a language combobox, a startup checkbox "Open at login" and a check for updates checkbox. Appearance has a theme combobox, a font size spinbox and a Show toolbar checkbox. Network has a proxy field, a port spinbox and a timeout slider. Privacy has Share usage data and Save history checkboxes and a Clear history button. OK, Cancel and Apply at the bottom right}
{{window -t Settings
    {tabs -p fill
        {tab -t General {combobox -t Language} {checkbutton -t {{Open at login} {Check for updates}}}}
        {tab -t Appearance {combobox -t Theme} {spinbox -t {{Font size}}} {checkbutton -t {{Show toolbar}}}}
        {tab -t Network {entry -t Proxy} {spinbox -t Port} {scale -t Timeout}}
        {tab -t Privacy {checkbutton -t {{Share usage data} {Save history}}} {button -t {{Clear history}}}}}
    {buttons -p {bottom right} {button -t OK -o {-command ok}} {button -t Cancel -o {-command cancel}} {button -t Apply -o {-command apply}}}}}
{
general
{a General page with a language combobox, an Open at login checkbox and a Check for updates checkbox}
{{combobox -t Language} {checkbutton -t {{Open at login} {Check for updates}}}}
appearance
{an Appearance page with a theme combobox with Light, Dark and Auto, a font size spinbox from 8 to 32, and a Show toolbar checkbox}
{{combobox -t Theme -o {-values {Light Dark Auto}}} {spinbox -t {{Font size}} -o {-from 8 -to 32}} {checkbutton -t {{Show toolbar}}}}
network
{a Network page with a proxy host entry, a port spinbox and a timeout slider}
{{form {entry -t {{Proxy host}}} {spinbox -t Port} {scale -t Timeout}}}
privacy
{a Privacy page with checkboxes Share usage data and Save history, and a Clear history button}
{{checkbutton -t {{Share usage data} {Save history}}} {button -t {{Clear history}}}}
buttons
{OK, Cancel and Apply buttons at the bottom right}
{{buttons -p {bottom right} {button -t {OK Cancel Apply}}}}
}

}
