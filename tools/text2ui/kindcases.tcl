# SPDX-License-Identifier: MIT
#
# The kind cases of text to UI: hand-written requests of each new kind
# and option, with the gold of each, in groups. They went in before the
# rules of the options were tuned, and the tuning may read them. The
# fresh set of the new kinds (freshwide.tcl) is the count that no one
# tunes on.

set kindcases {
    {a text field with the placeholder Email}
    {single: entry text=Email} options
    {an entry 25 characters wide}
    {single: entry width=25} options
    {a password field}
    {single: entry show=*} options
    {a password input with a Login button below it}
    {col: entry show=* | button text=Login} options
    {a disabled Submit button}
    {single: button text=Submit state=disabled} options
    {a classic button that says Old}
    {single: button text=Old look=classic} options
    {a padded blue label Welcome}
    {single: label text=Welcome color=blue padding=12} options
    {a wide input field with a Search button to its right}
    {row: entry width=30 | button text=Search} options
    {a grayed out text field}
    {single: entry state=disabled} options
    {a big bold red button Delete with lots of padding}
    {single: button text=Delete color=red size=large weight=bold padding=20} options
    {a raised button that says Go with a 2 pixel border}
    {single: button text=Go borderwidth=2 relief=raised} options
    {a red button with hover color yellow and hover text color black}
    {single: button color=red activebackground=yellow activeforeground=black} options
    {a label anchored west, left justified, with wrap length 200}
    {single: label anchor=w justify=left wraplength=200} options
    {a button Info with the bitmap info, image on the left}
    {single: button text=Info bitmap=info compound=left} options
    {a button of class Tool with the cursor hand2}
    {single: button class=Tool cursor=hand2} options
    {a Save button that runs onSave}
    {single: button text=Save command=onSave} options
    {a button with default state active and disabled text color gray}
    {single: button default=active disabledforeground=gray} options
    {a label with text color blue in font Courier 14}
    {single: label font={Courier 14} foreground=blue} options
    {a button 3 lines tall with highlight color orange}
    {single: button height=3 highlightcolor=orange} options
    {a label with highlight background gray and highlight thickness 2}
    {single: label highlightbackground=gray highlightthickness=2} options
    {a button with the image star and hover relief sunken}
    {single: button image=star overrelief=sunken} options
    {a label Hi with horizontal padding 10 and vertical padding 4}
    {single: label text=Hi padx=10 pady=4} options
    {a Next button with repeat delay 400 and repeat interval 100}
    {single: button text=Next repeatdelay=400 repeatinterval=100} options
    {a button in state active with ttk style Accent.TButton}
    {single: button state=active style=Accent.TButton} options
    {a label that is not focusable bound to status}
    {single: label takefocus=0 textvariable=status} options
    {a button with underline 0 and width 12}
    {single: button width=12 underline=0} options
    {a label with background yellow and padding 8}
    {single: label color=yellow padding=8} options
    {a button anchored north, right justified, wrap at 150}
    {single: button anchor=n justify=right wraplength=150} options
    {a Login button in font Helvetica with highlight background gray}
    {single: button text=Login font=Helvetica highlightbackground=gray} options
    {a button with highlight thickness 0 and horizontal padding 20}
    {single: button highlightthickness=0 padx=20} options
    {a button with vertical padding 8 that takes focus}
    {single: button pady=8 takefocus=1} options
    {a button with text variable title}
    {single: button textvariable=title} options
    {a label with hover color blue and hover text color white}
    {single: label activebackground=blue activeforeground=white} options
    {a label with the bitmap warning and a 3 pixel border}
    {single: label bitmap=warning borderwidth=3} options
    {a label of class Fancy with the image logo, image on the top}
    {single: label class=Fancy compound=top image=logo} options
    {a label with the cursor watch and disabled text color gray}
    {single: label cursor=watch disabledforeground=gray} options
    {a label 2 lines tall with highlight color red}
    {single: label height=2 highlightcolor=red} options
    {a sunken label in state disabled}
    {single: label state=disabled relief=sunken} options
    {a label with ttk style Heading.TLabel and underline 1}
    {single: label style=Heading.TLabel underline=1} options
    {a label 20 characters wide that says Name}
    {single: label text=Name width=20} options
    {a text field with a yellow background and blue text}
    {single: entry color=yellow foreground=blue} inputs
    {an entry with a 3 pixel border, sunken relief, in Courier 14}
    {single: entry borderwidth=3 font={Courier 14} relief=sunken} inputs
    {an entry of class Query with ttk style Search.TEntry}
    {single: entry class=Query style=Search.TEntry} inputs
    {a text field with a hand cursor, linked to the variable name}
    {single: entry cursor=hand2 textvariable=name} inputs
    {a read only entry with read only background gray}
    {single: entry state=readonly readonlybackground=gray} inputs
    {a disabled entry with disabled background white and disabled text gray}
    {single: entry state=disabled disabledbackground=white disabledforeground=gray} inputs
    {an entry that does not export the selection, not focusable}
    {single: entry exportselection=0 takefocus=0} inputs
    {an entry with focus highlight color orange, highlight background gray, highlight thickness 2}
    {single: entry highlightbackground=gray highlightcolor=orange highlightthickness=2} inputs
    {a text field with caret color red, caret width 3, caret border 1}
    {single: entry insertbackground=red insertborderwidth=1 insertwidth=3} inputs
    {an entry with blink on time 600 and blink off time 300}
    {single: entry insertofftime=300 insertontime=600} inputs
    {an entry that validates on key, validated by checkInput, invalid command beep}
    {single: entry invalidcommand=beep validate=key validatecommand=checkInput} inputs
    {a right justified entry with placeholder Amount in gray placeholder color}
    {single: entry text=Amount justify=right placeholderforeground=gray} inputs
    {an entry with selection color blue, selected text color white, selection border 1}
    {single: entry selectbackground=blue selectborderwidth=1 selectforeground=white} inputs
    {an entry with horizontal scroll command hscroll}
    {single: entry xscrollcommand=hscroll} inputs
    {a text area 10 lines tall and 40 characters wide}
    {single: text width=40 height=10} inputs
    {a text area with undo, max undo 50, and auto separators}
    {single: text autoseparators=1 maxundo=50 undo=1} inputs
    {a text editor with a block cursor, word wrapped, tab style wordprocessor}
    {single: text blockcursor=1 tabstyle=wordprocessor wrap=word} inputs
    {a text area with tabs at 40 and line spacing 2}
    {single: text spacing2=2 tabs=40} inputs
    {a text area with space above lines 4 and space below lines 8}
    {single: text spacing1=4 spacing3=8} inputs
    {a text area starting at line 5 and ending at line 20}
    {single: text endline=20 startline=5} inputs
    {a text area with caret when unfocused hollow and inactive selection color gray}
    {single: text inactiveselectbackground=gray insertunfocussed=hollow} inputs
    {a text editor with horizontal padding 6 and vertical padding 4, that sets the grid}
    {single: text padx=6 pady=4 setgrid=1} inputs
    {a text area with vertical scroll command vscroll and x scroll command hscroll}
    {single: text xscrollcommand=hscroll yscrollcommand=vscroll} inputs
    {a disabled text area with a white background, blue text, and a groove border}
    {single: text color=white state=disabled foreground=blue relief=groove} inputs
    {a text area in Courier 14 with a 2 pixel border and a hand cursor}
    {single: text borderwidth=2 cursor=hand2 font={Courier 14}} inputs
    {a text area with focus highlight color blue, highlight background gray, highlight thickness 1, not focusable}
    {single: text highlightbackground=gray highlightcolor=blue highlightthickness=1 takefocus=0} inputs
    {a text area with caret color red, caret width 2, caret border 1, blink on time 400, blink off time 200}
    {single: text insertbackground=red insertborderwidth=1 insertofftime=200 insertontime=400 insertwidth=2} inputs
    {a text area with selection color yellow, selected text color black, selection border 0, that does not export the selection}
    {single: text exportselection=0 selectbackground=yellow selectborderwidth=0 selectforeground=black} inputs
    {a spinbox from 0 to 10 in increments of 2}
    {single: spinbox from=0 to=10 increment=2} inputs
    {a spinbox with values Small, Medium and Large that wraps around}
    {single: spinbox values={Small Medium Large} wrap=1} inputs
    {a spinbox with the format %.2f that calls refresh}
    {single: spinbox command=refresh format=%.2f} inputs
    {a spinbox with arrow color gray, arrow cursor hand2, arrow relief flat, pressed arrow relief sunken}
    {single: spinbox buttonbackground=gray buttoncursor=hand2 buttondownrelief=sunken buttonuprelief=flat} inputs
    {a spinbox with repeat delay 400 and repeat interval 100, hover background yellow}
    {single: spinbox activebackground=yellow repeatdelay=400 repeatinterval=100} inputs
    {a read only spinbox with read only background gray, 8 characters wide}
    {single: spinbox width=8 state=readonly readonlybackground=gray} inputs
    {a disabled spinbox with disabled background white and disabled text gray}
    {single: spinbox state=disabled disabledbackground=white disabledforeground=gray} inputs
    {a spinbox with a green background, white text, in Helvetica 18, right justified}
    {single: spinbox color=green font={Helvetica 18} foreground=white justify=right} inputs
    {a spinbox with a 2 pixel border, raised relief, a watch cursor, of class Counter}
    {single: spinbox borderwidth=2 class=Counter cursor=watch relief=raised} inputs
    {a spinbox with ttk style Small.TSpinbox, linked to the variable count, not focusable}
    {single: spinbox style=Small.TSpinbox takefocus=0 textvariable=count} inputs
    {a spinbox with placeholder Qty, placeholder color gray, masked with *}
    {single: spinbox text=Qty show=* placeholderforeground=gray} inputs
    {a spinbox that validates on focusout, validated by isNumber, invalid command onBad}
    {single: spinbox invalidcommand=onBad validate=focusout validatecommand=isNumber} inputs
    {a spinbox with focus highlight color red, highlight background white, highlight thickness 3}
    {single: spinbox highlightbackground=white highlightcolor=red highlightthickness=3} inputs
    {a spinbox with caret color blue, caret width 1, caret border 2, blink on time 800, blink off time 500}
    {single: spinbox insertbackground=blue insertborderwidth=2 insertofftime=500 insertontime=800 insertwidth=1} inputs
    {a spinbox with selection color green, selected text color white, selection border 2, that does not export the selection}
    {single: spinbox exportselection=0 selectbackground=green selectborderwidth=2 selectforeground=white} inputs
    {a spinbox with horizontal scroll command onScrollX}
    {single: spinbox xscrollcommand=onScrollX} inputs
}
