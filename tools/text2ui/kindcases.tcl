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
}
