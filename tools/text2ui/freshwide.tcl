# SPDX-License-Identifier: MIT
#
# Fresh requests for the new widget kinds and options. A person wrote them by hand.
# They are frozen. No train run and no tuning reads them.

set freshwide {
    {a text field with the placeholder Your name} {single: entry text={Your name}} inputs
    {big red input box} {single: entry color=red size=large} inputs
    {password box, 20 characters wide} {single: entry show=* width=20} inputs
    {multiline text area} {single: text height=5} inputs
    {text area 8 lines tall with the words Notes here} {single: text text={Notes here} height=8} inputs
    {spinbox from 1 to 10} {single: spinbox from=1 to=10} inputs
    {a small disabled textbox} {single: entry size=small state=disabled} inputs
    {password input with a Sign in button underneath} {col: entry show=* | button text={Sign in}} inputs
    {an input on the left and a Search button on the right} {row: entry | button text=Search} inputs
    {number field starting at 5, step 5, max 50} {single: spinbox to=50 increment=5 value=5} inputs
    {a wide classic text field} {single: entry look=classic width=30} inputs
    {pasword field in green} {single: entry color=green show=*} inputs
    {a bold entry that says "Hello there"} {single: entry text={Hello there} weight=bold} inputs
    {big text area with 10 lines and padding} {single: text size=large height=10 padding=12} inputs
    {label Email above an input} {col: label text=Email | entry} inputs
    {spinner for Quantity from 1 to 99 set to 3} {single: spinbox text=Quantity from=1 to=99 value=3} inputs
    {narrow input box} {single: entry width=8} inputs
    {a form with name, email and password fields} unsupported inputs
    {a purple password field, disabled} {single: entry color=purple show=* state=disabled} inputs
    {tiny spinbox between 0 and 5} {single: spinbox size=small from=0 to=5} inputs
    {a calendar date picker} unsupported inputs
    {multi-line text box that says Type your message} {single: text text={Type your message} height=5} inputs
    {plain tk entry with width 15} {single: entry look=classic width=15} inputs
    {multi-line text area below a Send button} {col: button text=Send | text height=5} inputs
    {a padded textbox with the text "abc"} {single: entry text=abc padding=12} inputs
    {a checkbox that says Remember me, ticked} {single: checkbutton text={Remember me} checked=1} choices
    {checkbutton "Enable sound"} {single: checkbutton text={Enable sound}} choices
    {radio button Yes} {single: radiobutton text=Yes} choices
    {a selected radiobutton labeled Medium} {single: radiobutton text=Medium checked=1} choices
    {dropdown with options Small, Medium, Large} {single: combobox values={Small Medium Large}} choices
    {combobox with New York, Paris and Tokyo} {single: combobox values={{New York} Paris Tokyo}} choices
    {list of apples, pears, plums} {single: listbox values={apples pears plums}} choices
    {big blue checkbox saying Agree} {single: checkbutton text=Agree color=blue size=large} choices
    {disabled checkbox Auto save} {single: checkbutton text={Auto save} state=disabled} choices
    {dropdown showing Pick one with choices A, B, C} {single: combobox text={Pick one} values={A B C}} choices
    {two radio buttons, Male on top and Female below} {col: radiobutton text=Male | radiobutton text=Female} choices
    {checkbox Dark mode with a combobox of themes Light, Dark to the right} {row: checkbutton text={Dark mode} | combobox values={Light Dark}} choices
    {a listbox 6 lines tall with Mon, Tue, Wed} {single: listbox height=6 values={Mon Tue Wed}} choices
    {red bold checkbox, Danger zone} {single: checkbutton text={Danger zone} color=red weight=bold} choices
    {classic checkbutton labeled Verbose} {single: checkbutton text=Verbose look=classic} choices
    {dropdwon with Yes and No} {single: combobox values={Yes No}} choices
    {small green radio button "Option B"} {single: radiobutton text={Option B} color=green size=small} choices
    {a list with items one two three, 30 wide} {single: listbox width=30 values={one two three}} choices
    {checkbox Subscribe above radio Daily} {col: checkbutton text=Subscribe | radiobutton text=Daily} choices
    {combo box with padding and options Left, Center, Right} {single: combobox values={Left Center Right} padding=12} choices
    {three checkboxes: A, B and C} unsupported choices
    {a tree view of files} unsupported choices
    {checked checkbox "I accept"} {single: checkbutton text={I accept} checked=1} choices
    {listbox of colors Red, Green, Blue under a label Pick colors} {col: label text={Pick colors} | listbox values={Red Green Blue}} choices
    {disabled dropdown with Alpha, Beta} {single: combobox values={Alpha Beta} state=disabled} choices
    {slider from 0 to 100} {single: scale from=0 to=100} ranges
    {vertical slider} {single: scale orient=vertical} ranges
    {scale between 1 and 10 set to 4} {single: scale from=1 to=10 value=4} ranges
    {progress bar half full} {single: progressbar value=50} ranges
    {progress bar 75% done} {single: progressbar value=75} ranges
    {busy progress bar} {single: progressbar mode=indeterminate} ranges
    {full progressbar in green} {single: progressbar color=green value=100} ranges
    {big vertical scale min 0 max 255 at 128} {single: scale size=large from=0 to=255 value=128 orient=vertical} ranges
    {slider with step 5 from 0 to 50} {single: scale from=0 to=50 resolution=5} ranges
    {a slider with a label Volume below it} {col: scale | label text=Volume} ranges
    {progress bar above a Cancel button} {col: progressbar | button text=Cancel} ranges
    {indeterminate progressbar, 300 wide} {single: progressbar width=300 mode=indeterminate} ranges
    {small disabled slider} {single: scale size=small state=disabled} ranges
    {classic scale from 1 to 5} {single: scale look=classic from=1 to=5} ranges
    {progress bar 20 percent full with padding} {single: progressbar value=20 padding=12} ranges
    {sldier, red, going from -10 to 10, starting at 0} {single: scale color=red from=-10 to=10 value=0} ranges
    {progress bar named Loading at 60%} {single: progressbar text=Loading value=60} ranges
    {a scale on the left and a progress bar on the right} {row: scale | progressbar} ranges
    {purple vertical progress bar} {single: progressbar color=purple orient=vertical} ranges
    {wide slider 0 to 1000} {single: scale width=30 from=0 to=1000} ranges
    {slider set to 30} {single: scale value=30} ranges
    {a gauge dial} unsupported ranges
    {slider, progress bar, and a button} unsupported ranges
    {little teal progress bar at 10%} {single: progressbar color=teal size=small value=10} ranges
    {scale with min 5 max 15 and a bold caption Level} {single: scale text=Level weight=bold from=5 to=15} ranges
    {a box titled Options around a checkbox that says Fast} {in: labelframe text=Options | checkbutton text=Fast} containers
    {labelframe "Network" with an entry inside} {in: labelframe text=Network | entry} containers
    {a horizontal separator} {single: separator} containers
    {vertical separator} {single: separator orient=vertical} containers
    {an empty frame} {single: frame} containers
    {frame with padding containing a Done button} {in: frame padding=12 | button text=Done} containers
    {big group box called Audio with a slider inside} {in: labelframe text=Audio size=large | scale} containers
    {a button OK above a separator} {col: button text=OK | separator} containers
    {a label, a line, then an entry} unsupported containers
    {classic labelframe titled Misc around a label saying Hi} {in: labelframe text=Misc look=classic | label text=Hi} containers
    {a red frame} {single: frame color=red} containers
    {box with title Login around a password field} {in: labelframe text=Login | entry show=*} containers
    {labelframe Colors containing a dropdown of Red, Blue} {in: labelframe text=Colors | combobox values={Red Blue}} containers
    {a titled box "Progress" with extra padding, with a progress bar in it} {in: labelframe text=Progress padding=20 | progressbar} containers
    {separator below a label Title} {col: label text=Title | separator} containers
    {a bold titled group Advanced around a checkbutton Debug} {in: labelframe text=Advanced weight=bold | checkbutton text=Debug} containers
    {tabbed notebook with 3 tabs} unsupported containers
    {small blue labelframe named Info} {single: labelframe text=Info color=blue size=small} containers
    {frame inside which is a listbox with a, b, c} {in: frame | listbox values={a b c}} containers
    {groupbox titled Size containing spinbox from 1 to 9} {in: labelframe text=Size | spinbox from=1 to=9} containers
    {a frame 400 wide} {single: frame width=400} containers
    {disabled labelframe Extras around a button Run} {in: labelframe text=Extras state=disabled | button text=Run} containers
    {a labeled box, Name, with a multi-line text area inside} {in: labelframe text=Name | text height=5} containers
    {a frame with padding 6 around a label Hello} {in: frame padding=6 | label text=Hello} containers
    {a split pane with two panels} unsupported containers
    {a Save button that turns orange when the mouse is over it} {single: button text=Save activebackground=orange} options
    {Quit button, the text goes red while pressed} {single: button text=Quit activeforeground=red} options
    {label Status anchored to the west} {single: label text=Status anchor=w} options
    {a button that shows the info icon} {single: button bitmap=info} options
    {label Total with border width 3 and a sunken relief} {single: label text=Total borderwidth=3 relief=sunken} options
    {button Go with class Fancy} {single: button text=Go class=Fancy} options
    {a Run button that calls doRun} {single: button text=Run command=doRun} options
    {Open button with the image folder above the text} {single: button text=Open compound=top image=folder} options
    {a Click button with a hand cursor} {single: button text=Click cursor=hand2} options
    {big default button OK} {single: button text=OK size=large default=active} options
    {a Stop button, grayed out, with gray disabled text} {single: button text=Stop state=disabled disabledforeground=gray} options
    {label Title in Helvetica 14} {single: label text=Title font={Helvetica 14}} options
    {label Hello with green text} {single: label text=Hello foreground=green} options
    {label Notice, 3 lines high} {single: label text=Notice height=3} options
    {Help button with a blue highlight background} {single: button text=Help highlightbackground=blue} options
    {Next button with a purple focus highlight color} {single: button text=Next highlightcolor=purple} options
    {a Back button with highlight thickness 2} {single: button text=Back highlightthickness=2} options
    {label saying Hello world, text centered} {single: label text={Hello world} justify=center} options
    {Raise button with overrelief raised} {single: button text=Raise overrelief=raised} options
    {an Apply button with padding 8} {single: button text=Apply padding=8} options
    {label Margin with padx 10 and pady 4} {single: label text=Margin padx=10 pady=4} options
    {a Flat button with flat relief} {single: button text=Flat relief=flat} options
    {repeating Add button, delay 300 and interval 50} {single: button text=Add repeatdelay=300 repeatinterval=50} options
    {Maybe button in the active state} {single: button text=Maybe state=active} options
    {a Fancy button with style Accent.TButton} {single: button text=Fancy style=Accent.TButton} options
    {Skip button that does not take focus} {single: button text=Skip takefocus=0} options
    {label showing the textvariable counter} {single: label textvariable=counter} options
    {File button with the first letter underlined} {single: button text=File underline=0} options
    {label Long text here, 20 wide, wrap at 200} {single: label text={Long text here} width=20 wraplength=200} options
    {label Name, anchored east, left of a bold Edit button with border 2} {row: label text=Name anchor=e | button text=Edit weight=bold borderwidth=2} options
}
