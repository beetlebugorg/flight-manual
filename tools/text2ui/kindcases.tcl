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
    {a checkbox Remember me that is checked, with the state variable remember}
    {single: checkbutton text={Remember me} checked=1 variable=remember} choices
    {a checkbox Subscribe with on value agreed and off value declined}
    {single: checkbutton text=Subscribe offvalue=declined onvalue=agreed} choices
    {a check box with no indicator and off relief raised}
    {single: checkbutton indicatoron=0 offrelief=raised} choices
    {a checkbox with check color green and the selected image tick}
    {single: checkbutton selectcolor=green selectimage=tick} choices
    {a checkbox with tristate image dash and tristate value mixed}
    {single: checkbutton tristateimage=dash tristatevalue=mixed} choices
    {a red checkbox Agree with hover color yellow and hover text color black}
    {single: checkbutton text=Agree color=red activebackground=yellow activeforeground=black} choices
    {a checkbox anchored west, left justified, with wrap length 200}
    {single: checkbutton anchor=w justify=left wraplength=200} choices
    {a checkbox with the bitmap info and a 2 pixel border}
    {single: checkbutton bitmap=info borderwidth=2} choices
    {a checkbox of class Toggle with the cursor hand2 that runs refresh}
    {single: checkbutton class=Toggle command=refresh cursor=hand2} choices
    {a checkbox with the image star, image on the left, disabled text color gray}
    {single: checkbutton compound=left disabledforeground=gray image=star} choices
    {a checkbox Dark mode in font Courier 14 with text color blue}
    {single: checkbutton text={Dark mode} font={Courier 14} foreground=blue} choices
    {a checkbox 2 lines tall with highlight color orange, highlight background gray, highlight thickness 1}
    {single: checkbutton height=2 highlightbackground=gray highlightcolor=orange highlightthickness=1} choices
    {a checkbox with relief groove and hover relief sunken}
    {single: checkbutton overrelief=sunken relief=groove} choices
    {a checkbox with padding 8, horizontal padding 10 and vertical padding 4}
    {single: checkbutton padding=8 padx=10 pady=4} choices
    {a disabled checkbox with ttk style Switch.TCheckbutton that is not focusable}
    {single: checkbutton state=disabled style=Switch.TCheckbutton takefocus=0} choices
    {a checkbox with text variable title, underline 0, 20 characters wide}
    {single: checkbutton width=20 textvariable=title underline=0} choices
    {a radio button Small with the radio value small and the selection variable size}
    {single: radiobutton text=Small value=small variable=size} choices
    {a selected radio button Large with its value large}
    {single: radiobutton text=Large value=large checked=1} choices
    {a radio button without an indicator, off relief flat, check color blue}
    {single: radiobutton indicatoron=0 offrelief=flat selectcolor=blue} choices
    {a radio button with the selected image tick, tristate image dash, tristate value partial}
    {single: radiobutton selectimage=tick tristateimage=dash tristatevalue=partial} choices
    {a blue radio button with hover color gray and hover text color white}
    {single: radiobutton color=blue activebackground=gray activeforeground=white} choices
    {a radio button anchored east, right justified, wrap length 150}
    {single: radiobutton anchor=e justify=right wraplength=150} choices
    {a radio button with the bitmap question, a 3 pixel border, of class Choice}
    {single: radiobutton bitmap=question borderwidth=3 class=Choice} choices
    {a radio button that calls onSave with the cursor watch}
    {single: radiobutton command=onSave cursor=watch} choices
    {a radio button with the image logo, image on the top, disabled text color gray}
    {single: radiobutton compound=top disabledforeground=gray image=logo} choices
    {a radio button in Helvetica 18 with text color red}
    {single: radiobutton font={Helvetica 18} foreground=red} choices
    {a radio button 3 lines tall with highlight color red, highlight background white, highlight thickness 2}
    {single: radiobutton height=3 highlightbackground=white highlightcolor=red highlightthickness=2} choices
    {a raised radio button with hover relief groove}
    {single: radiobutton overrelief=groove relief=raised} choices
    {a radio button with padding 4, horizontal padding 8, vertical padding 2}
    {single: radiobutton padding=4 padx=8 pady=2} choices
    {a disabled radio button in ttk style Big.TRadiobutton that takes focus}
    {single: radiobutton state=disabled style=Big.TRadiobutton takefocus=1} choices
    {a radio button with text variable message, underline 1, 12 characters wide}
    {single: radiobutton width=12 textvariable=message underline=1} choices
    {a dropdown with options Small, Medium and Large}
    {single: combobox values={Small Medium Large}} choices
    {a dropdown with the placeholder Pick one, 20 characters wide}
    {single: combobox text={Pick one} width=20} choices
    {a read only dropdown with the choices Red, Green and Blue, filled on open by loadItems}
    {single: combobox values={Red Green Blue} state=readonly postcommand=loadItems} choices
    {a combo box 5 lines tall, right justified, in Courier 14}
    {single: combobox height=5 font={Courier 14} justify=right} choices
    {a dropdown with a yellow background, blue text, and gray placeholder color}
    {single: combobox color=yellow foreground=blue placeholderforeground=gray} choices
    {a combobox of class Picker with a hand cursor, linked to the variable size}
    {single: combobox class=Picker cursor=hand2 textvariable=size} choices
    {a dropdown that validates on key, validated by checkInput, invalid command beep}
    {single: combobox invalidcommand=beep validate=key validatecommand=checkInput} choices
    {a dropdown masked with *, that does not export the selection, not focusable}
    {single: combobox show=* exportselection=0 takefocus=0} choices
    {a dropdown in ttk style Big.TCombobox with horizontal scroll command hscroll}
    {single: combobox style=Big.TCombobox xscrollcommand=hscroll} choices
    {a listbox with items Apple, Banana and Cherry, multiple selection}
    {single: listbox values={Apple Banana Cherry} selectmode=multiple} choices
    {a list box with active style dotbox and the empty text "No items"}
    {single: listbox activestyle=dotbox emptytext={No items}} choices
    {a listbox 8 lines tall and 30 characters wide, list variable fruits}
    {single: listbox width=30 height=8 listvariable=fruits} choices
    {a listbox with selection color blue, selected text color white, selection border 1}
    {single: listbox selectbackground=blue selectborderwidth=1 selectforeground=white} choices
    {a listbox with a gray background, black text, sunken relief, and a 2 pixel border}
    {single: listbox color=gray borderwidth=2 foreground=black relief=sunken} choices
    {a listbox with focus highlight color orange, highlight background gray, highlight thickness 2}
    {single: listbox highlightbackground=gray highlightcolor=orange highlightthickness=2} choices
    {a disabled listbox with disabled text color gray in Helvetica 18}
    {single: listbox state=disabled disabledforeground=gray font={Helvetica 18}} choices
    {a right justified listbox with a watch cursor that sets the grid}
    {single: listbox cursor=watch justify=right setgrid=1} choices
    {a listbox that does not export the selection, not focusable, with vertical scroll command vscroll and x scroll command hscroll}
    {single: listbox exportselection=0 takefocus=0 xscrollcommand=hscroll yscrollcommand=vscroll} choices
    {a checkbox I agree above a Continue button}
    {col: checkbutton text={I agree} | button text=Continue} choices
    {a dropdown with options Low and High next to a Go button}
    {row: combobox values={Low High} | button text=Go} choices
    {a label Fruits above a listbox with items Apple and Pear}
    {col: label text=Fruits | listbox values={Apple Pear}} choices
    {two radio buttons: Yes and No}
    {col: radiobutton text=Yes | radiobutton text=No} choices
    {a slider from 0 to 100 set to 30}
    {single: scale from=0 to=100 value=30} ranges
    {a vertical slider with step size 5 and a big step of 20}
    {single: scale resolution=5 orient=vertical bigincrement=20} ranges
    {a classic slider with 3 digits that shows its value, with the label Volume}
    {single: scale text=Volume look=classic digits=3 showvalue=1} ranges
    {a slider 300 pixels long with ticks every 25}
    {single: scale length=300 tickinterval=25} ranges
    {a slider with handle length 30, handle relief sunken, and track color gray}
    {single: scale sliderlength=30 sliderrelief=sunken troughcolor=gray} ranges
    {a slider with the state variable volume that calls refresh}
    {single: scale command=refresh variable=volume} ranges
    {a slider of class Knob with a hand cursor in ttk style Big.TScale}
    {single: scale class=Knob cursor=hand2 style=Big.TScale} ranges
    {a disabled slider that is not focusable}
    {single: scale state=disabled takefocus=0} ranges
    {a blue slider with hover color yellow and a 2 pixel border}
    {single: scale color=blue activebackground=yellow borderwidth=2} ranges
    {a slider in Courier 14 with text color red, sunken relief}
    {single: scale font={Courier 14} foreground=red relief=sunken} ranges
    {a slider with focus highlight color orange, highlight background gray, highlight thickness 2}
    {single: scale highlightbackground=gray highlightcolor=orange highlightthickness=2} ranges
    {a slider with repeat delay 400 and repeat interval 100, 15 characters wide}
    {single: scale width=15 repeatdelay=400 repeatinterval=100} ranges
    {a slider with min 1 and max 10 that hides its value}
    {single: scale from=1 to=10 showvalue=0} ranges
    {a progress bar at 40 percent}
    {single: progressbar value=40} ranges
    {a progress bar with maximum 200 and value 50}
    {single: progressbar value=50 maximum=200} ranges
    {an indeterminate progress bar 300 pixels long}
    {single: progressbar mode=indeterminate length=300} ranges
    {a vertical loading bar with animation phase 2}
    {single: progressbar orient=vertical phase=2} ranges
    {a progress bar of class Meter with a watch cursor, stored in the variable done}
    {single: progressbar class=Meter cursor=watch variable=done} ranges
    {a progress bar in ttk style Thin.TProgressbar that takes focus}
    {single: progressbar style=Thin.TProgressbar takefocus=1} ranges
    {a progress bar Loading above a Cancel button}
    {col: progressbar text=Loading | button text=Cancel} ranges
    {a label Volume next to a slider from 0 to 11}
    {row: label text=Volume | scale from=0 to=11} ranges
    {a progress bar in mode determinate}
    {single: progressbar mode=determinate} ranges
    {a group box Settings with the title at the top right}
    {single: labelframe text=Settings labelanchor=ne} containers
    {a labelframe Options with the title widget title}
    {single: labelframe text=Options labelwidget=title} containers
    {a classic group box Account with its own colormap, as a container, with the visual best}
    {single: labelframe text=Account look=classic colormap=new container=1 visual=best} containers
    {a group box Details 200 characters wide and 5 lines tall with padding 8}
    {single: labelframe text=Details width=200 height=5 padding=8} containers
    {a blue group box Profile with text color white in Helvetica 18}
    {single: labelframe text=Profile color=blue font={Helvetica 18} foreground=white} containers
    {a group box with a 2 pixel border, groove relief, and a hand cursor}
    {single: labelframe borderwidth=2 cursor=hand2 relief=groove} containers
    {a group box of class Section in ttk style Card.TLabelframe that is not focusable}
    {single: labelframe class=Section style=Card.TLabelframe takefocus=0} containers
    {a group box with focus highlight color orange, highlight background gray, highlight thickness 2}
    {single: labelframe highlightbackground=gray highlightcolor=orange highlightthickness=2} containers
    {a group box Name with horizontal padding 10, vertical padding 4, and underline 0}
    {single: labelframe text=Name padx=10 pady=4 underline=0} containers
    {a frame 300 characters wide and 4 lines tall}
    {single: frame width=300 height=4} containers
    {a gray frame with a 3 pixel border and sunken relief}
    {single: frame color=gray borderwidth=3 relief=sunken} containers
    {a classic panel with its own colormap, as a container, with the visual truecolor}
    {single: frame look=classic colormap=new container=1 visual=truecolor} containers
    {a frame with padding 12 and a watch cursor}
    {single: frame padding=12 cursor=watch} containers
    {a frame of class Holder in ttk style Card.TFrame that takes focus}
    {single: frame class=Holder style=Card.TFrame takefocus=1} containers
    {a frame with focus highlight color blue, highlight background white, highlight thickness 1}
    {single: frame highlightbackground=white highlightcolor=blue highlightthickness=1} containers
    {a frame with horizontal padding 8 and vertical padding 6}
    {single: frame padx=8 pady=6} containers
    {a vertical separator}
    {single: separator orient=vertical} containers
    {a separator of class Rule with a hand cursor in ttk style Thin.TSeparator, not focusable}
    {single: separator class=Rule cursor=hand2 style=Thin.TSeparator takefocus=0} containers
    {a divider with orientation horizontal}
    {single: separator} containers
    {a label Name above a separator}
    {col: label text=Name | separator} containers
    {a group box Login next to a Help button}
    {row: labelframe text=Login | button text=Help} containers
}
