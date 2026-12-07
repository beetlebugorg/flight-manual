# SPDX-License-Identifier: MIT
#
# The hand set of text to UI for complex windows: 200 requests, written
# as people write them, each with its gold. It is a test set only: it
# went in before any parser ran on it, "t2t.tcl eval -set hand" prints
# only the counts, and no fix comes from a look at its failures.
#
# The gold of a request is the spec of the things that it asks for, and
# the tree is the build of that spec (t2t::build), so the layout rules
# of the grammar give the frames. A spec is a list of nodes:
#   KIND ?-t TEXTS? ?-n COUNT? ?-p PLACE? ?-o OPTIONS? ?CHILD ...?
# TEXTS is a list (one node for each text), PLACE a list of place words
# (left right top bottom fill center). A top node "window -t TITLE"
# gives the title of the window, and its children are the top nodes.
# The gold "none" marks a request out of the grammar: the right answer
# is a message, not a window.

namespace eval t2t::hand {}

# The window node of the generator for a spec.
proc t2t::hand::node {spec} {
    set kind [lindex $spec 0]
    set opts {}
    set i 1
    while {$i < [llength $spec] && [lindex $spec $i] in {-t -n -p -o}} {
        dict set opts [lindex $spec $i] [lindex $spec [expr {$i+1}]]
        incr i 2
    }
    set kids [lmap c [lrange $spec $i end] {node $c}]
    t2t::gen::node $kind -t [t2t::dget $opts -t {}] -n [t2t::dget $opts -n {}] \
        -p [t2t::dget $opts -p {}] -o [t2t::dget $opts -o {}] -k $kids
}
proc t2t::hand::gold {spec} {
    if {$spec eq "none"} {return none}
    if {[llength $spec] == 1 && [lindex $spec 0 0] eq "window"} {
        set win [node [lindex $spec 0]]
    } else {
        set win [t2t::gen::node window -k [lmap c $spec {node $c}]]
    }
    t2t::build [t2t::gen::mentionList $win]
}

# The requests and their specs.
set t2t::hand::set {
{a login form with username and password fields, a remember-me checkbox, and Sign in / Cancel buttons at the bottom right}
{{window -t Login {entry -t {Username Password}} {checkbutton -t {Remember-me}} {button -t {{Sign in} Cancel} -p {bottom right}}}}

{a settings window with tabs General and Advanced; General has a theme combobox and a font size spinbox}
{{window -t Settings {tabs {tab -t General {combobox -t Theme} {spinbox -t {{Font size}}}} {tab -t Advanced}}}}

{a toolbar with Open, Save, and a search field on the right, a list on the left and a text area filling the rest}
{{toolbar {button -t Open} {button -t Save} {entry -t Search -p right}} {listbox -p left} {text -p fill}}

{a music player: album art on the left, title and artist labels, a progress slider, and play/pause/next buttons}
{{canvas -p left} {label -t {Title Artist}} {scale -t Progress} {button -t {Play Pause Next}}}

{sign up page. name, email, password, confirm password. a checkbox "I agree to the terms" and a big Create account button}
{{window -t {{Sign up}} {entry -t {Name Email Password {Confirm password}}} {checkbutton -t {{I agree to the terms}}} {button -t {{Create account}}}}}

{i need a simple dialog that asks "Save changes?" with Yes No and Cancel buttons}
{{label -t {{Save changes?}}} {button -t {Yes No Cancel}}}

{Make a contact form: Name, Email, Subject fields and a big text area for the message, then a Send button at the bottom right}
{{window -t Contact {entry -t {Name Email Subject}} {text -t Message} {button -t Send -p {bottom right}}}}

{file manager - list of files on the left, preview on the right}
{{listbox -p left} {canvas -p right}}

{text editor with a menu bar (File, Edit, Help), a big text area and a status bar at the bottom}
{{menubar {menu -t File} {menu -t Edit} {menu -t Help}} {text} {label -p bottom}}

{a window with three tabs: Profile, Security, Notifications}
{{tabs {tab -t Profile} {tab -t Security} {tab -t Notifications}}}

{ok/cancel dialog}
{{button -t {OK Cancel}}}

{a calculator}
none

{create a search window: a search box and a Go button next to it, results list below filling the rest}
none

{make a preferences dialog with a dark mode checkbox, a language dropdown and OK Cancel buttons bottom right}
{{window -t Preferences {checkbutton -t {{Dark mode}}} {combobox -t Language} {button -t {OK Cancel} -p {bottom right}}}}

{chat app layout: list of contacts on the left side, messages area that fills the rest, and at the bottom a text field and a Send button}
none

{toolbar with New, Open, Save, Print buttons and below it a canvas that fills the window}
{{toolbar {button -t {New Open Save Print}}} {canvas -p fill}}

{give me a form for a shipping address: street, city, zip code, country dropdown, and Continue button}
{{window -t {{Shipping address}} {entry -t {Street City {Zip code}}} {combobox -t Country} {button -t Continue}}}

{a volume slider and a mute checkbox}
{{scale -t Volume} {checkbutton -t Mute}}

{a dialog with a label "Are you sure you want to delete this file?" and Delete and Cancel buttons aligned right at the bottom}
{{label -t {{Are you sure you want to delete this file?}}} {button -t {Delete Cancel} -p {bottom right}}}

{a menu bar with File and Edit menus. File has New, Open, Save and Quit. Edit has Undo, Redo, Cut, Copy, Paste}
{{menubar {menu -t File {item -t New} {item -t Open} {item -t Save} {item -t Quit}} {menu -t Edit {item -t Undo} {item -t Redo} {item -t Cut} {item -t Copy} {item -t Paste}}}}

{downloads window with a list of downloads and a progress bar under it, plus Pause and Cancel buttons}
{{window -t Downloads {listbox} {progressbar} {button -t {Pause Cancel}}}}

{Login screen w/ email + password and a "Forgot password?" link-ish button, Log in button}
{{window -t Login {entry -t {Email Password}} {button -t {{Forgot password?}}} {button -t {{Log in}}}}}

{a split view: folders list on the left and a text area on the right}
{{split {listbox -t Folders -p left} {text -p right}}}

{payment form with card number, expiry, cvv, name on card, and a Pay now button}
{{window -t Payment {entry -t {{Card number} Expiry CVV {Name on card}}} {button -t {{Pay now}}}}}

{photo viewer: big image area that fills the window, with Previous and Next buttons at the bottom center}
{{canvas -p fill} {button -t {Previous Next} -p {bottom center}}}

{i want a settings page with sections Display and Sound. Display has a brightness slider; Sound has a volume slider and a mute checkbox}
{{window -t Settings {group -t Display {scale -t Brightness}} {group -t Sound {scale -t Volume} {checkbutton -t Mute}}}}

{todo list app: entry at the top to type a task with an Add button, the list of tasks, and a Clear completed button at the bottom}
none

{a frame with two radio buttons Light and Dark}
{{radiobutton -t {Light Dark}}}

{create a wizard step with a title label "Step 2 of 3", an email field, and Back / Next buttons in the bottom right corner}
{{label -t {{Step 2 of 3}}} {entry -t Email} {button -t {Back Next} -p {bottom right}}}

{a status bar at the bottom that says Ready}
{{label -t Ready -p bottom}}

{an email client: menu bar with File, Edit, View; a toolbar with New, Reply, Forward and Delete; folder list on the left and the message text filling the rest}
{{menubar {menu -t File} {menu -t Edit} {menu -t View}} {toolbar {button -t {New Reply Forward Delete}}} {listbox -p left} {text -p fill}}

{some buttons}
none

{make a profile editor: avatar image on the left, and on the right fields for display name, bio, and website, with a Save button}
{{canvas -p left} {entry -t {{Display name} Bio Website}} {button -t Save}}

{a window called Connect to server with host and port fields, a use SSL checkbox and Connect + Cancel}
{{window -t {{Connect to server}} {entry -t Host} {spinbox -t Port} {checkbutton -t {{Use SSL}}} {button -t {Connect Cancel}}}}

{please build: notebook with tabs "Account", "Billing". in Account: name entry, email entry. in Billing: plan dropdown, a progress bar}
{{tabs {tab -t Account {entry -t {Name Email}}} {tab -t Billing {combobox -t Plan} {progressbar}}}}

{A dashboard with three groups: CPU, Memory and Disk, each with a progress bar}
{{group -t CPU {progressbar}} {group -t Memory {progressbar}} {group -t Disk {progressbar}}}

{media player with a video area filling the window, and at the bottom a seek slider and play, pause, stop buttons}
{{canvas -p fill} {scale -p bottom} {button -t {Play Pause Stop} -p bottom}}

{feedback form: rating slider 1-10, a comments text box, and a submit button}
{{window -t Feedback {scale -t Rating} {text -t Comments} {button -t Submit}}}

{search bar at the top and a list of results below}
{{entry -t Search -p top} {listbox}}

{an About dialog: app icon, a label with the app name, a label with the version, and a Close button}
{{window -t About {canvas} {label -t {{App name} Version}} {button -t Close}}}

{2 checkboxes: Bold and Italic}
{{checkbutton -t {Bold Italic}}}

{a form with First name, Last name, Age (spinbox) and Gender (dropdown)}
{{entry -t {{First name} {Last name}}} {spinbox -t Age} {combobox -t Gender}}

{create a print dialog with printer dropdown, copies spinbox, a "print in color" checkbox, and Print / Cancel at the bottom right}
{{window -t Print {combobox -t Printer} {spinbox -t Copies} {checkbutton -t {{Print in color}}} {button -t {Print Cancel} -p {bottom right}}}}

{an IDE: menu bar File Edit View Run Help, toolbar with Run and Stop, a project list on the left, the editor filling the middle, and an output log at the bottom}
{{menubar {menu -t File} {menu -t Edit} {menu -t View} {menu -t Run} {menu -t Help}} {toolbar {button -t {Run Stop}}} {listbox -t Project -p left} {text -p fill} {text -t Output -p bottom}}

{make a window that has a label Hello World and a button Quit under it}
{{label -t {{Hello World}}} {button -t Quit}}

{a vertical split with a canvas on top and a text area at the bottom}
{{split {canvas -p top} {text -p bottom}}}

{i need a font picker: a list of fonts, a size spinbox, a bold checkbox, an italic checkbox, a preview label and OK/Cancel}
{{listbox -t Fonts} {spinbox -t Size} {checkbutton -t Bold} {checkbutton -t Italic} {label -t Preview} {button -t {OK Cancel}}}

{weather widget with city label, temperature label, an icon, and a Refresh button}
{{label -t {City Temperature}} {canvas} {button -t Refresh}}

{register form - username, email, password, repeat password, a newsletter checkbox and Register button}
{{window -t Register {entry -t {Username Email Password {Repeat password}}} {checkbutton -t Newsletter} {button -t Register}}}

{a toolbar on top with Back Forward Refresh and an address bar on the right, then a big page area filling the rest}
{{toolbar {button -t {Back Forward Refresh}} {entry -t Address -p right}} {canvas -p fill}}

{give me a timer: a big label showing 00:00, and Start Stop Reset buttons}
{{label -t {00:00}} {button -t {Start Stop Reset}}}

{A window with a text area and a scrollbar}
none

{a group box "Options" with checkboxes Wrap lines, Show line numbers, Auto save}
{{group -t Options {checkbutton -t {{Wrap lines} {Show line numbers} {Auto save}}}}}

{a form: Title, Author, Year spinbox, Genre combo, and Add book button bottom right}
{{entry -t {Title Author}} {spinbox -t Year} {combobox -t Genre} {button -t {{Add book}} -p {bottom right}}}

{tabs: General (with a name field and a description text area), Permissions (with three checkboxes Read, Write, Execute)}
{{tabs {tab -t General {entry -t Name} {text -t Description}} {tab -t Permissions {checkbutton -t {Read Write Execute}}}}}

{product page: product image left, name and price labels, quantity spinbox, Add to cart button}
{{canvas -p left} {label -t {Name Price}} {spinbox -t Quantity} {button -t {{Add to cart}}}}

{create a log viewer with a filter field at the top, the log text filling the window, and a Clear button at the bottom}
{{entry -t Filter -p top} {text -p fill} {button -t Clear -p bottom}}

{a progress dialog: label "Copying files...", progress bar, Cancel button}
{{label -t {{Copying files...}}} {progressbar} {button -t Cancel}}

{small window with a slider for brightness and one for contrast}
{{scale -t Brightness} {scale -t Contrast}}

{an equalizer with five sliders}
{{scale -n 5}}

{a quiz screen: question label, four radio buttons A B C D, and a Submit button}
{{label -t Question} {radiobutton -t {A B C D}} {button -t Submit}}

{put a list on the left and two buttons Add and Remove on the right}
{{listbox -p left} {button -t {Add Remove} -p right}}

{settings with tabs General, Network, Advanced. Network has proxy host, proxy port and a use proxy checkbox. Advanced has a Reset all button}
{{window -t Settings {tabs {tab -t General} {tab -t Network {entry -t {{Proxy host}}} {spinbox -t {{Proxy port}}} {checkbutton -t {{Use proxy}}}} {tab -t Advanced {button -t {{Reset all}}}}}}}

{database connection: server, database, user, password, test connection button, and OK Cancel at the bottom}
{{entry -t {Server Database User Password}} {button -t {{Test connection}}} {button -t {OK Cancel} -p bottom}}

{a bar of buttons at the bottom: Help on the left, OK and Cancel on the right}
none

{make me a stopwatch window. label for the time, start, lap and reset buttons, list of laps}
{{window -t Stopwatch {label -t Time} {button -t {Start Lap Reset}} {listbox -t Laps}}}

{A drawing app: toolbar with Pen, Eraser, Fill, Clear and a canvas below that fills everything}
{{toolbar {button -t {Pen Eraser Fill Clear}}} {canvas -p fill}}

{color picker: red, green, blue sliders and a preview box}
{{scale -t {Red Green Blue}} {canvas -t Preview}}

{a two-pane window, tree of folders left and list of files right}
none

{Create a bug report form with Title, a Severity dropdown, a Steps to reproduce text area and Submit/Cancel}
{{entry -t Title} {combobox -t Severity} {text -t {{Steps to reproduce}}} {button -t {Submit Cancel}}}

{label "Username" with an entry next to it}
{{entry -t Username}}

{a window with a menubar: File (Open, Save, Exit) and Help (About)}
{{menubar {menu -t File {item -t Open} {item -t Save} {item -t Exit}} {menu -t Help {item -t About}}}}

{simple note app: list of notes on the left, note text on the right filling the rest, toolbar with New and Delete}
{{listbox -t Notes -p left} {text -p fill} {toolbar {button -t {New Delete}}}}

{a login with google button and a login with email button}
{{button -t {{Login with Google}}} {button -t {{Login with email}}}}

{two text fields side by side}
none

{a game over dialog: Game over label, score label, Play again and Quit buttons}
{{label -t {{Game over} Score}} {button -t {{Play again} Quit}}}

{installer step: license text area, an I accept checkbox, and Back, Next, Cancel buttons aligned to the right at the bottom}
{{text -t License} {checkbutton -t {{I accept}}} {button -t {Back Next Cancel} -p {bottom right}}}

{a window titled Export with a format combobox, a quality slider, a include metadata checkbox, and export button}
{{window -t Export {combobox -t Format} {scale -t Quality} {checkbutton -t {{Include metadata}}} {button -t Export}}}

{put three buttons in a row: Left, Center, Right}
{{button -t {Left Center Right}}}

{a toolbar with bold italic underline toggles and a font size spinbox, and a text area under it}
{{toolbar {checkbutton -t {Bold Italic Underline}} {spinbox -t {{Font size}}}} {text}}

{a terminal emulator window, a text area filling everything and an input field at the bottom}
{{text -p fill} {entry -p bottom}}

{a sidebar on the left with Home, Search and Library buttons, and a content area on the right}
none

{make a screen with a welcome label, an image, and Get started button at the bottom}
{{label -t Welcome} {canvas} {button -t {{Get started}} -p bottom}}

{form with labels and entries for Host, Port, Username, Password and a Connect button}
{{entry -t {Host Port Username Password}} {button -t Connect}}

{a recipe app: recipes list left, details right with title label, ingredients list and instructions text}
{{listbox -t Recipes -p left} {label -t Title} {listbox -t Ingredients} {text -t Instructions}}

{an alarm clock: hour spinbox, minute spinbox, an enabled checkbox and a Set alarm button}
{{spinbox -t {Hour Minute}} {checkbutton -t Enabled} {button -t {{Set alarm}}}}

{a notebook with Tab 1 and Tab 2}
{{tabs {tab -t {{Tab 1}}} {tab -t {{Tab 2}}}}}

{i want a slider on the left and a progressbar on the right}
{{scale -p left} {progressbar -p right}}

{newsletter signup: email entry, subscribe button}
{{entry -t Email} {button -t Subscribe}}

{an image editor with a toolbar (Crop, Rotate, Resize), the image filling the window, and a zoom slider at the bottom}
{{toolbar {button -t {Crop Rotate Resize}}} {canvas -p fill} {scale -t Zoom -p bottom}}

{a window with File Edit View Help menus, and nothing else}
{{menubar {menu -t File} {menu -t Edit} {menu -t View} {menu -t Help}}}

{Make a checkout: shipping group with address and city, payment group with card number, and a Place order button}
{{window -t Checkout {group -t Shipping {entry -t {Address City}}} {group -t Payment {entry -t {{Card number}}}} {button -t {{Place order}}}}}

{a dialog with a message label and an OK button centered at the bottom}
{{label -t Message} {button -t OK -p {bottom center}}}

{a separator between two labels, Top and Bottom}
none

{a column of 4 checkboxes}
{{checkbutton -n 4}}

{create the layout of a file open dialog: a path entry at the top, a list of files filling the rest, a file name field and Open / Cancel buttons at the bottom right}
{{entry -t Path -p top} {listbox -p fill} {entry -t {{File name}}} {button -t {Open Cancel} -p {bottom right}}}

{a tabbed window with tabs Inbox, Sent, Drafts, each tab has a list}
{{tabs {tab -t Inbox {listbox}} {tab -t Sent {listbox}} {tab -t Drafts {listbox}}}}

{music player with a playlist on the right, cover art on the left, and previous play next buttons}
{{listbox -t Playlist -p right} {canvas -p left} {button -t {Previous Play Next}}}

{build me a mortgage calculator: loan amount, interest rate, years (spinbox), a Calculate button and a result label}
{{entry -t {{Loan amount} {Interest rate}}} {spinbox -t Years} {button -t Calculate} {label -t Result}}

{a window with an entry and a button}
{{entry} {button}}

{a login box: user name + pass, button}
{{entry -t {{User name} Pass}} {button}}

{a frame with title Filters containing a category dropdown, a price slider and an in stock checkbox, then a list of products}
{{group -t Filters {combobox -t Category} {scale -t Price} {checkbutton -t {{In stock}}}} {listbox -t Products}}

{tabs Overview and Details; Overview has a summary label and a chart canvas; Details has a text area}
{{tabs {tab -t Overview {label -t Summary} {canvas -t Chart}} {tab -t Details {text}}}}

{a window with three buttons stacked vertically: Start, Options, Exit}
{{button -t {Start Options Exit}}}

{screen with an image at the top and a caption label below}
{{canvas -p top} {label -t Caption}}

{a todo app with a toolbar (Add, Delete, Done) and a list filling the window}
{{toolbar {button -t {Add Delete Done}}} {listbox -p fill}}

{video call window: big video area, small self view on the right, mute camera and hang up buttons at the bottom}
none

{an account page: avatar, name label, email label, Edit profile and Log out buttons}
{{canvas} {label -t {Name Email}} {button -t {{Edit profile} {Log out}}}}

{a combobox for country and a combobox for city}
{{combobox -t {Country City}}}

{a settings dialog with a Display section (resolution dropdown, fullscreen checkbox) and a Audio section (master volume slider), plus Apply and Close at the bottom right}
{{window -t Settings {group -t Display {combobox -t Resolution} {checkbutton -t Fullscreen}} {group -t Audio {scale -t {{Master volume}}}} {button -t {Apply Close} -p {bottom right}}}}

{a list of items with Up, Down, Remove buttons on the right side}
{{listbox} {button -t {Up Down Remove} -p right}}

{show a progress bar and a label saying 45% complete}
{{progressbar} {label -t {{45% complete}}}}

{a chess board canvas with a list of moves on the right}
{{canvas} {listbox -t Moves -p right}}

{a pomodoro timer: big time label, Start and Reset buttons, a sessions spinbox and a sound checkbox}
{{label -t Time} {button -t {Start Reset}} {spinbox -t Sessions} {checkbutton -t Sound}}

{make a GUI for a unit converter: a value entry, a from units dropdown, a to units dropdown, and a result label}
{{entry -t Value} {combobox -t {{From units} {To units}}} {label -t Result}}

{an rss reader: feeds list on the left, articles list in the middle, article text on the right}
none

{a window with tabs Login and Register. Login: email, password, Log in button. Register: name, email, password, Sign up button}
{{tabs {tab -t Login {entry -t {Email Password}} {button -t {{Log in}}}} {tab -t Register {entry -t {Name Email Password}} {button -t {{Sign up}}}}}}

{a "Rename file" dialog with a new name field and Rename/Cancel buttons}
{{window -t {{Rename file}} {entry -t {{New name}}} {button -t {Rename Cancel}}}}

{bottom bar with a status label on the left and a progress bar on the right}
none

{some kind of admin panel with a users list on the left and on the right user details: name, email, role dropdown, active checkbox, Save and Delete buttons}
{{listbox -t Users -p left} {entry -t {Name Email}} {combobox -t Role} {checkbutton -t Active} {button -t {Save Delete}}}

{create a small form with a name entry and an OK button}
{{entry -t Name} {button -t OK}}

{a window with a scale from 0 to 100}
{{scale}}

{a find and replace dialog: find what, replace with, match case checkbox, whole words checkbox, and Find next, Replace, Replace all, Close buttons}
{{entry -t {{Find what} {Replace with}}} {checkbutton -t {{Match case} {Whole words}}} {button -t {{Find next} Replace {Replace all} Close}}}

{a page with a heading "Welcome", a paragraph label, and a Continue button aligned right}
{{label -t {Welcome Paragraph}} {button -t Continue -p right}}

{spreadsheet app}
none

{a window that has a toolbar with Zoom in and Zoom out, and a map canvas filling the rest}
{{toolbar {button -t {{Zoom in} {Zoom out}}}} {canvas -t Map -p fill}}

{an options panel with radio buttons for Small Medium Large and a checkbox Remember my choice}
{{group -t Options {radiobutton -t {Small Medium Large}} {checkbutton -t {{Remember my choice}}}}}

{password change form: current password, new password, confirm new password, Change password button}
{{entry -t {{Current password} {New password} {Confirm new password}}} {button -t {{Change password}}}}

{a status bar with Ready at the bottom of a window that has a text area}
{{text} {label -t Ready -p bottom}}

{a dialog box with an input field for your name and buttons OK and Cancel}
{{entry -t Name} {button -t {OK Cancel}}}

{3 tabs: Home, Search, Settings}
{{tabs {tab -t Home} {tab -t Search} {tab -t Settings}}}

{a calculator-like keypad with buttons 1 2 3}
{{button -t {1 2 3}}}

{mail compose window: To, Cc, Subject entries, message body text filling the rest, and Send / Discard buttons at the bottom right}
{{entry -t {To Cc Subject}} {text -p fill} {button -t {Send Discard} -p {bottom right}}}

{a menu bar with a File menu that has Open and Quit, and a canvas}
{{menubar {menu -t File {item -t Open} {item -t Quit}}} {canvas}}

{a sound settings window: output device combobox, input device combobox, volume slider, test button}
{{window -t {{Sound settings}} {combobox -t {{Output device} {Input device}}} {scale -t Volume} {button -t Test}}}

{Make a label that says Loading and a progress bar}
{{label -t Loading} {progressbar}}

{a dialog to add a contact: name, phone, email, a notes text box, Save at the bottom}
{{entry -t {Name Phone Email}} {text -t Notes} {button -t Save -p bottom}}

{a window with left panel of buttons (Home, Profile, Settings) and a text area on the right}
none

{an image gallery: thumbnails list on the left and the selected image on the right filling the space}
{{listbox -t Thumbnails -p left} {canvas -p fill}}

{a toolbar at the top with Undo and Redo and a canvas}
{{toolbar {button -t {Undo Redo}}} {canvas}}

{a form to book a flight: from, to, date, passengers spinbox, class radio buttons Economy and Business, Search flights button}
{{entry -t {From To Date}} {spinbox -t Passengers} {radiobutton -t {Economy Business}} {button -t {{Search flights}}}}

{show 2 progress bars, one for download one for upload}
{{progressbar -t {Download Upload}}}

{an app with a menu (File > New, Open, Save as) and a toolbar with New and Open}
{{menubar {menu -t File {item -t New} {item -t Open} {item -t {{Save as}}}}} {toolbar {button -t {New Open}}}}

{a login window titled Welcome back with email and password and a Sign in button at the bottom}
{{window -t {{Welcome back}} {entry -t {Email Password}} {button -t {{Sign in}} -p bottom}}}

{a settings tab view with 2 tabs: Appearance (theme dropdown, font size slider) and Privacy (send usage data checkbox, clear history button)}
{{tabs {tab -t Appearance {combobox -t Theme} {scale -t {{Font size}}}} {tab -t Privacy {checkbutton -t {{Send usage data}}} {button -t {{Clear history}}}}}}

{make a panel named Statistics with labels Games, Wins, Losses}
{{group -t Statistics {label -t {Games Wins Losses}}}}

{a window with a label at the top that says Choose a file, a list of files, and Open Cancel buttons}
{{label -t {{Choose a file}} -p top} {listbox} {button -t {Open Cancel}}}

{a slider with a label next to it showing the value}
none

{create an RSVP form with name, number of guests spinbox, a meal choice dropdown, a comments area, and Send RSVP}
{{window -t RSVP {entry -t Name} {spinbox -t {{Number of guests}}} {combobox -t {{Meal choice}}} {text -t Comments} {button -t {{Send RSVP}}}}}

{a git client: branches list on the left, commit message text area, Commit and Push buttons at the bottom right}
{{listbox -t Branches -p left} {text -t {{Commit message}}} {button -t {Commit Push} -p {bottom right}}}

{a mixer with 3 vertical sliders}
none

{just a big text area}
{{text}}

{A window with two groups side by side: Input and Output}
none

{settings: theme (light/dark radio), font (combobox), autosave (checkbox), Save button}
{{radiobutton -t {Light Dark}} {combobox -t Font} {checkbutton -t Autosave} {button -t Save}}

{a screen with a canvas for a game and a score label at the top}
{{canvas} {label -t Score -p top}}

{an order summary: items list, total label at the bottom right, Checkout button}
none

{a dialog to pick a date: day, month and year spinboxes and OK}
{{spinbox -t {Day Month Year}} {button -t OK}}

{login page with username field, password field, show password checkbox, login button and a register button}
{{window -t Login {entry -t {Username Password}} {checkbutton -t {{Show password}}} {button -t Login} {button -t Register}}}

{a toolbar with Cut Copy Paste and a separator then Undo Redo}
none

{make me a notes window with a list of notes on the left side and a big editor filling the rest, plus New Note and Delete buttons at the bottom}
{{window -t Notes {listbox -p left} {text -p fill} {button -t {{New Note} Delete} -p bottom}}}

{a window with an image on the left and text on the right}
{{canvas -p left} {text -p right}}

{a form, Email field, Subscribe btn, Unsubscribe btn}
{{entry -t Email} {button -t Subscribe} {button -t Unsubscribe}}

{options dialog with groups General (startup checkbox, language combobox) and Updates (check for updates checkbox, update channel combobox) and OK Cancel Apply buttons at the bottom right}
{{window -t Options {group -t General {checkbutton -t Startup} {combobox -t Language}} {group -t Updates {checkbutton -t {{Check for updates}}} {combobox -t {{Update channel}}}} {button -t {OK Cancel Apply} -p {bottom right}}}}

{a notification popup with a message and a Dismiss button}
{{label -t Message} {button -t Dismiss}}

{a window: menu bar (File, Help), a text area, and a label at the bottom showing Line 1, Column 1}
{{menubar {menu -t File} {menu -t Help}} {text} {label -t {{Line 1, Column 1}} -p bottom}}

{a list on the right and a canvas filling the rest}
{{listbox -p right} {canvas -p fill}}

{a survey with three questions, each with yes/no radio buttons}
none

{make a window with a toolbar containing a Refresh button and a search entry on the right, and a list below}
{{toolbar {button -t Refresh} {entry -t Search -p right}} {listbox}}

{a tip calculator: bill amount entry, tip percent slider, a split between spinbox, and a label for the total}
{{entry -t {{Bill amount}}} {scale -t {{Tip percent}}} {spinbox -t {{Split between}}} {label -t Total}}

{progress window: "Installing..." label, progress bar, and a Cancel button at the bottom right}
{{label -t {Installing...}} {progressbar} {button -t Cancel -p {bottom right}}}

{a dialog called Go to line with a line number spinbox and Go and Cancel buttons}
{{window -t {{Go to line}} {spinbox -t {{Line number}}} {button -t {Go Cancel}}}}

{an app with tabs Library, Store, Friends and a status label at the bottom}
{{tabs {tab -t Library} {tab -t Store} {tab -t Friends}} {label -p bottom}}

{a password generator: length slider, checkboxes for uppercase, numbers and symbols, a Generate button and an output entry}
{{scale -t Length} {checkbutton -t {Uppercase Numbers Symbols}} {button -t Generate} {entry -t Output}}

{create a window w/ a canvas that takes all the space and a toolbar at the bottom with Draw and Erase}
{{canvas -p fill} {toolbar -p bottom {button -t {Draw Erase}}}}

{a login form but with a company logo on top}
none

{a translation tool: source language dropdown, source text area, a Translate button, target language dropdown, and target text area}
{{combobox -t {{Source language}}} {text -t {{Source text}}} {button -t Translate} {combobox -t {{Target language}}} {text -t {{Target text}}}}

{a window with a list of songs filling it and a now playing label at the bottom with a pause button}
{{listbox -t Songs -p fill} {label -t {{Now playing}} -p bottom} {button -t Pause -p bottom}}

{a print preview: page canvas filling the window, and a toolbar at the top with Print, Zoom in, Zoom out, Close}
{{canvas -p fill} {toolbar -p top {button -t {Print {Zoom in} {Zoom out} Close}}}}

{a two column layout}
none

{an alert with an error icon, a message "Something went wrong" and Retry / Cancel}
{{canvas} {label -t {{Something went wrong}}} {button -t {Retry Cancel}}}

{account settings: tabs Profile (name, bio text area, avatar image) and Security (current password, new password, two factor checkbox)}
{{tabs {tab -t Profile {entry -t Name} {text -t Bio} {canvas -t Avatar}} {tab -t Security {entry -t {{Current password} {New password}}} {checkbutton -t {{Two factor}}}}}}

{hey can u make a window with like a dropdown for picking a color and a button that says apply}
{{combobox -t Color} {button -t Apply}}

{a weather app with a city search field at the top, a big icon, temp and conditions labels and a 5 day forecast list}
{{entry -t {{City search}} -p top} {canvas} {label -t {Temp Conditions}} {listbox -t {{5 day forecast}}}}

{a form with a Name label and entry, Age label and spinbox, and a Submit button on the right bottom}
{{entry -t Name} {spinbox -t Age} {button -t Submit -p {bottom right}}}

{a toolbar with three buttons: Play, Pause and Stop}
{{toolbar {button -t {Play Pause Stop}}}}

{i want a big canvas with a slider under it}
{{canvas} {scale}}

{a key-value editor: a list of keys on the left, value text on the right, and Add, Remove buttons at the bottom}
{{listbox -t Keys -p left} {text -t Value -p right} {button -t {Add Remove} -p bottom}}

{an app window with a left list of chats and on the right a messages list, a message entry, and a Send button}
{{listbox -t Chats -p left} {listbox -t Messages} {entry -t Message} {button -t Send}}

{settings with General and Advanced tabs, each tab having a Reset button}
{{tabs {tab -t General {button -t Reset}} {tab -t Advanced {button -t Reset}}}}

{a dialog with a checkbox "Don't show again" and an OK button}
{{checkbutton -t {{Don't show again}}} {button -t OK}}

{a server monitor with CPU and RAM progress bars and a log text area that fills the rest}
{{progressbar -t {CPU RAM}} {text -t Log -p fill}}

{a wizard: a big image on the left, title and description labels, and Back Next Finish buttons at the bottom right}
{{canvas -p left} {label -t {Title Description}} {button -t {Back Next Finish} -p {bottom right}}}

{a scoreboard with labels Home and Away and + buttons for each}
none

{a file upload form: a file path entry, a Browse button, a description field and an Upload button at the bottom}
{{entry -t {{File path}}} {button -t Browse} {entry -t Description} {button -t Upload -p bottom}}

{a menu bar with Game (New game, Quit) and Help (How to play, About), and a canvas for the board}
{{menubar {menu -t Game {item -t {{New game}}} {item -t Quit}} {menu -t Help {item -t {{How to play}}} {item -t About}}} {canvas -t Board}}

{a window with a search field, a Search button, and a results area that fills the rest}
{{entry -t Search} {button -t Search} {text -t Results -p fill}}

{make an input form with 5 text fields}
{{entry -n 5}}

{a contact card: photo on the left, name, phone, and email labels on the right}
{{canvas -t Photo -p left} {label -t {Name Phone Email} -p right}}

{timer settings: work minutes spinbox, break minutes spinbox, a long break every combobox, OK button}
{{spinbox -t {{Work minutes} {Break minutes}}} {combobox -t {{Long break every}}} {button -t OK}}

{a podcast player: episode list on the left, and on the right the episode title label, a description text, a progress slider, and play / skip buttons}
{{listbox -t Episodes -p left} {label -t {{Episode title}}} {text -t Description} {scale -t Progress} {button -t {Play Skip}}}
}
