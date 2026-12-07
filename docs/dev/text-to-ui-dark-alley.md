# Text to UI: Dark Alley as an eval app

Dark Alley is a ztk system monitor. This page splits its GUI into goal windows for the text-to-UI eval. The specs are in `tests/text2tree-apps.tcl`. They are frozen eval data and never train data.

## The app

Dark Alley has one main window and two overlays. The code is in `ui/` of the Dark Alley repo (`app.tcl`, `ui/tk/`, `ui/tk/views/`).

The main window has these parts:

- A toolbar at the top: host title and subtitle, a search button for the palette, a state pill (Live, Paused, No source, Source lost), a Pause button, and a theme button.
- A nav on the left with 9 views and a foot with the source and the interval.
- A row of crumbs with back and forward buttons and a filter entry.
- A content area. It shows one view at a time: Overview, Processes, CPU, Memory, Disks, Network, GPU, Sensors, and one tab for the OS (Linux, macOS, or Windows).
- A timeline at the bottom with a cursor you drag.
- A detail pane in a panedwindow for a drill-down.

The overlays are the command palette (an entry and a list of results) and the confirm box (a scrim, a question, and two buttons).

Dark Alley has no menu bar and no notebook. The views switch from the nav. All charts are drawn on a canvas.

## The panels

### The window frame

It has the toolbar, the nav, the crumbs, the content, and the timeline.

> A system monitor window. At the top a toolbar with the host name, a search button, a status label, a Pause button and a theme button. On the left a list of views: Overview, Processes, CPU, Memory, Disks, Network, GPU, Sensors, Linux. Next to it back and forward buttons and a filter box, then a big content area. A timeline slider at the bottom.

### Overview

Six summary tiles with a number and a sparkline, a short list of the top processes, and charts of the last 60 seconds.

> An overview page with six small tiles for CPU, Memory, Disk, Network, GPU and Power. Each tile has a title, a big value and a little chart. Below it a table of the top five processes, and two charts for the last minute.

### Processes

A large table of processes with sortable columns, a scrollbar, and a foot with key hints.

> A process list. A table with columns PID, Name, CPU, Memory, Threads and Trend, click a header to sort, a scroll bar on the right. At the bottom hints for the keys: / filter, t tree, Enter open, k end process.

### CPU

One meter and one sparkline for each core, in two groups: P cores and E cores.

> A CPU page with two boxes, Performance cores and Efficiency cores. Each box has a row of meters with a label and a percent for each core. Above them the frequency and the load.

### Memory and Disks

A stacked bar of the memory parts, a top users list, and for each disk an I/O meter and the space of each mount.

> A memory page: a long stacked bar for used, cached and free, a legend under it, and a list of the top users. Under it a disks section with one progress bar for each mount and the free space as a label.

### Network, GPU, and Sensors

Cards with stats, meters, and lines. Sensors also have temperatures, fans, and the battery.

> A sensors page with three boxes: Temperatures, Fans and Battery. Each has labels with a value and a progress bar. A line chart of the power use below.

### The OS tab (Linux)

A cgroup tree in a treeview, a table of units, containers, and pressure meters.

> A Linux tab with a tree of cgroups with columns CPU, Memory and Procs, a table of units with State, CPU and Memory, and three meters for the pressure of CPU, memory and I/O.

### The command palette

An overlay: an entry and a list of results. Up, Down, Return, and Escape work.

> A command palette: a search box at the top and a list of results under it. Typing filters the list. Arrow keys move, Enter runs, Escape closes.

### The confirm box

> A box that asks "End process 4120?" with the process name, and the buttons End process and Cancel at the bottom right.

## The whole app

> A system monitor. Toolbar on top with the host name, a search button, a Live status, Pause and Theme buttons. A list of views on the left: Overview, Processes, CPU, Memory, Disks, Network, GPU, Sensors, Linux. In the middle a back and a forward button, a filter box, and a table of processes with PID, Name, CPU, Memory and Threads columns and a scroll bar. Under it a row of key hints. A timeline slider at the very bottom and a status line with the source and the interval.

## The gap

Counts are uses in `ui/tk/` of Dark Alley (150 `frame` calls, 33 `bind`, 65 `ztk::class`). The table is ordered by how much of the app each gap blocks.

| Gap | What the program space lacks | Uses in Dark Alley |
|---|---|---|
| Canvas drawing | A canvas has no items: lines, polygons, rectangles, ovals, text, tags. Every chart, meter, sparkline, and the timeline need them. | 23 canvases |
| Layout of frames | No `place` overlay, no flex grow, no wrap, no pool of rows. Layout is by class in a stylesheet. | 150 frames, 26 flex, 18 place |
| Treeview | No `ttk::treeview` with columns, headings, sort commands, tree items, and selection. | 10 |
| Bind on events | No `bind` of keys, clicks, motion, wheel, `<Configure>`, `<<TreeviewSelect>>`. | 33 |
| Style classes | No `ztk::class` and no per-node look (selected, muted, key, card). | 65 |
| Tooltips | No `ztk::tooltip` on a node. | 17 |
| Callbacks with args | `-command` takes a bare proc name only. The app passes lists such as `intent view procs`. | 18 |
| Clickable rows | A frame with children that takes a click. No kind for it. | 10 |
| Placeholder | Done: `-t` of a field out of a form is its `-placeholder`. | 4 |
| Scrollbars | No `ttk::scrollbar` linked to a list. | 1 |
| Panedwindow | `split` exists, but the app adds and forgets panes at run time. | 2 |
| Status bar | No kind. It is a row of labels at the bottom. | 1 |
| Menus and accelerators | Not used by Dark Alley. Used by the other eval apps. | 0 |
| Per-OS tabs | The OS tab changes by platform. No way to state it. | 1 |
| Sizes | Done for the options of `configure` (`-width`, `-height`). The pane option `-minwidth` is missing. | 5 (`-height`, `-minwidth`) |

The specs approximate: a canvas by `canvas`, a treeview by `listbox`, the nav by `listbox`, a clickable row by `button`, and a status line by `label`.

## The logic step

The model emits the UI tree and the names of the callbacks. The logic is not in the tree. It follows in three steps.

1. The build makes the code from the tree. The code has stubs for each callback name, for example `refresh`, `togglePause`, `sortBy`.
2. A binding table connects each stub to an intent of the app. `intent` calls go to the existing view models in `ui/model/`, which have no Tk and no clock.
3. A render proc reads the view model and fills the widgets: `configure -text`, `item -values`, and canvas items. The sampler thread and the ring give the data. The render runs with `after idle`.

Data sources are the sampler, the ring, and the session. They do not come from the tree. The eval checks only the tree and the callback names. The logic step has its own tests later.

## The eval

`t2t.tcl apps -model FILE -ztk ZTK` reads the prompt of each app and of each of its panels with the model, and scores each answer against its gold (`lib/text2ui/tree/score.tcl`):

- **Full.** The answer and the gold are the same tree when the widget options are removed.
- **Structure.** The F1 of the nodes. A node is its kind, its text, and the path of kinds from the root.
- **Options.** The F1 of the widget options. An option is its node, its name, and its value.

Then it runs the code of each answer in `ztk --headless` and counts the errors. `t2t.tcl train` prints the same scores at each mark of the curve.

The apps are Dark Alley (the goal), `vector` and `spreadsheet` (the windows of `examples/vector.tcl` and `examples/spreadsheet.tcl` of ztk, held out), and the file manager, the mail reader, and the settings dialog (made by hand, extra dev checks). The test `text2tree-22` checks that the generator has no sentence of the prompts of the held-out apps. Their texts share only these common words with the pools of the generator: Copy, Delete, Edit, File, Format, General, Opacity, Paste, Properties, Redo, Save, Status, Undo, and Width.

## Rounds

A cell is `full/cases structure options` for the whole window and its panels.

| Round | Change | Dark Alley | vector | spreadsheet | File manager | Mail reader | Settings | Model size |
|---|---|---|---|---|---|---|---|---|
