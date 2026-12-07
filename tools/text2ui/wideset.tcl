# SPDX-License-Identifier: MIT
#
# The held-out requests of the new kinds and options of text to UI,
# by group: made by "text2ui.tcl wideset" from the held-out pieces and
# texts, and frozen. No train run reads them.

set wideset {
    {generate the button showing Level and mtake it brown with a width of 15 in the classic look}
    {single: button text=Level color=brown look=classic width=15} options
    {add a wide caption, style Big.TLabel under a capttion painted cyan named Sign out}
    {col: label text={Sign out} color=teal | label width=30 style=Big.TLabel} options
    {build a label with violet color, text variable title with a teal coloured entry with the text Confirm before it}
    {row: entry text=Confirm color=teal | label color=purple textvariable=title} options
    {show the big pushbtton with bold text colored green showing Inbox, highlight color red with bound to message. also the big heavy button showing Exit that has the class Tool under the first one}
    {col: button text=Inbox color=green size=large weight=bold highlightcolor=red textvariable=message | button text=Exit size=large weight=bold class=Tool} options
    {give me one purple colored tsick box with the text "Temperature" and x padding 16 right of a default small button reading Username2 with text anchored sw}
    {row: button text=Username2 size=small anchor=sw default=active | checkbutton text=Temperature color=purple padx=16} options
    {mock up a yellow colored caption that reads Ahoy, text from the variable message with a border of 2}
    {single: label text=Ahoy color=yellow borderwidth=2 textvariable=message} options
    {can you make a bright pink option butto called Temperature. add one button with Finish on it with image placed bottom with borderwidth 2 at the bottom}
    {col: radiobutton text=Temperature color=pink | button text=Finish borderwidth=2 compound=bottom} options
    {draw the cyan colored pushbutton, pointer hand2. on its left, a pushbutton and make it green that has Exit on it}
    {row: button text=Exit color=green | button color=teal cursor=hand2} options
    {show me a padded label titled Your name with a heavy font}
    {single: label text={Your name} weight=bold padding=12} options
    {show me one caption with the words Hello! and x padding 8}
    {single: label text=Hello! padx=8} options
    {could you create a button, highlight thickness 2 and cursor xterm and undr the word Feedback and make it crimson}
    {col: button cursor=xterm highlightthickness=2 | label text=Feedback color=red} options
    {could you create a button titled Get started, focus ring color red takes focus and also the word Exit above thot}
    {col: label text=Exit | button text={Get started} highlightcolor=red takefocus=1} options
    {let me have a caption with "Enable" written on it in a red color with a 4 rows tall with highlight thickness 1}
    {single: label text=Enable color=red height=4 highlightthickness=1} options
    {build a yellow color pushbutton with Ahoy written on it with some padding then the word Duplicate down below}
    {col: button text=Ahoy color=yellow padding=12 | label text=Duplicate} options
    {i need a mini violet colored check box that says "Temperature" and put the button that shosw Archive with highlight background white, the bitmap hourglass under that}
    {col: checkbutton text=Temperature color=purple size=small | button text=Archive bitmap=hourglass highlightbackground=white} options
    {show me option button in the color white that says Score with justify left and highlight background white. add a text label that has Ahoy on it with 25 px padding that has pady 10 over it}
    {col: label text=Ahoy padding=25 pady=10 | radiobutton text=Score color=white highlightbackground=white justify=left} options
    {create the text label with the text Temperature in a white color that has with width 20 that has text variable title. add Import that is pink above}
    {col: label text=Import color=pink | label text=Temperature color=white width=20 textvariable=title} options
    {generate a teal caption and make it huge with the text Zoom with typeface Helvetica 18}
    {single: label text=Zoom color=teal size=large font={Helvetica 18}} options
    {add a push button titled "qux" with gray color with repeat after 300}
    {single: button text=qux color=gray repeatdelay=300} options
    {render the cyan colored caption with caption "Temperature" and also a bue coloured pushbutton with "Accept?" in it and disabled beneath it}
    {col: label text=Temperature color=teal | button text=Accept? color=blue state=disabled} options
    {make me the brown colored captio saying "Favorites", a red coloured push button with "Greeting" on it and repeat delay 400 under the first one please}
    {col: label text=Favorites color=brown | button text=Greeting color=red repeatdelay=400} options
    {build one button that shows Open file with hover relief raised with focus ring thickness 1 on top of the small push button with the word zork}
    {col: button text={Open file} highlightthickness=1 overrelief=raised | button text=zork size=small} options
    {make a window with the button small size painted violet reading baz with icon on the bottom plus some text Connect that is black on its left}
    {row: label text=Connect color=black | button text=baz color=purple size=small compound=bottom} options
    {let me have a button labeled Ahoy in the classic look just above label that says Brightness2}
    {col: button text=Ahoy look=classic | label text=Brightness2} options
    {could you create the caption with the txt Volume2, grey with text variable title}
    {single: label text=Volume2 color=gray textvariable=title} options
    {could you create one crimson colored push buttno with "Enable" in it with padding 30}
    {single: button text=Enable color=red padding=30} options
    {draw a violet colored label with the label "Proceed" then one mini push button saying Check out with no ttk, the state active up above}
    {col: button text={Check out} size=small look=classic state=active | label text=Proceed color=purple} options
    {render a btn wlth the label Mute with relief groove and text from the variable status}
    {single: button text=Mute relief=groove textvariable=status} options
    {i'd like a text label colored pink with text "Mute" with padding 12 plus baz to the right}
    {row: label text=Mute color=pink padding=12 | label text=baz} options
    {make a window with one text box with a grey background displaying Proceed. to its left, one mini brown color button Username2 with the image icon, border style flat}
    {row: button text=Username2 color=brown size=small image=icon relief=flat | entry text=Proceed color=gray} options
    {how about a cyan button called Tiny with disabled color black up above the label displaying Exit}
    {col: button text=Tiny color=teal disabledforeground=black | label text=Exit} options
    {add a wide pushbutton large size with bolded text with the label Tiny}
    {single: button text=Tiny size=large weight=bold width=30} options
    {give me a pushbutton called "Confirm", not clickable in the classic look and the phrase Launch before it}
    {row: label text=Launch | button text=Confirm look=classic state=disabled} options
    {mock up a classic label with the title Small. put a bolded pink seale and text color white right under it}
    {col: label text=Small look=classic | scale color=pink weight=bold foreground=white} options
    {render a smatll brown colored button that reads Enable, focus ring thickness 2 with some text "Sync", grey beneath}
    {col: button text=Enable color=brown size=small highlightthickness=2 | label text=Sync color=gray} options
    {we need one mini button coloren pink which says Tiny with padding 25 and also a password field with the text Greeting with alignment right under}
    {col: button text=Tiny color=pink size=small padding=25 | entry text=Greeting show=* justify=right} options
    {i want one disabled button titled Keep me posted colored white and put a bold label with the label Show more and make it smail above}
    {col: label text={Show more} size=small weight=bold | button text={Keep me posted} color=white state=disabled} options
    {could you create one button Your name that is tiny, image on the right and side padding 10}
    {single: button text={Your name} size=small compound=right padx=10} options
    {please make the text label that has Recent on it with hover color green then a button and make it yellow with the lbael "Launch" with icon on the center next to that}
    {row: label text=Recent activebackground=green | button text=Launch color=yellow compound=center} options
    {generate a bright grein range slider with the word Keep me posted with a plain tk btn with the label Count below}
    {col: scale text={Keep me posted} color=green | button text=Count look=classic} options
    {i need btn which says Sign out colored gray, font color yellow and font Helvetica}
    {single: button text={Sign out} color=gray font=Helvetica foreground=yellow} options
    {generate a btn marked Duplicate and which calls doQuit, text saying "Accept?" on its left}
    {row: label text=Accept? | button text=Duplicate command=doQuit} options
    {i want a white coloured pushbutton with caption "Username2" with the bitmap info then a pushbutton reading Small below}
    {col: button text=Username2 color=white bitmap=info | button text=Small} options
    {please make ridged giant button reading "Brightness2"}
    {single: button text=Brightness2 size=large relief=ridge} options
    {could you create a btn baz and wrap length 200. put the words Sync on top of that}
    {col: label text=Sync | button text=baz wraplength=200} options
    {show me a buttln labeled "Connect", class Tool right of a bright yellow tick box displaying "Reset", greyed out}
    {row: checkbutton text=Reset color=yellow state=disabled | button text=Connect class=Tool} options
    {i want to see a bolded bright yellow btn with the word "Level" with foreground color red. add the caption Show more, brown alongside it}
    {row: button text=Level color=yellow weight=bold foreground=red | label text={Show more} color=brown} options
    {show a white coloured pushbutton with the words Notes with highlight background blue, some text Duplicate underneath it}
    {col: button text=Notes color=white highlightbackground=blue | label text=Duplicate} options
    {show the btn with the words Get started, textvariable status}
    {single: button text={Get started} textvariable=status} options
    {show the mini white push button with the title zork above padded pushbutton in the color yellow named Your name}
    {col: button text=zork color=white size=small | button text={Your name} color=yellow padding=12} options
    {an input fild, orange}
    {single: entry color=orange} inputs
    {make me a spin box that has "Confirm" on it that is inactive and blink off time 300 with read only background gray up above a label in a violet color reading Play again please}
    {col: spinbox text=Confirm state=disabled insertofftime=300 readonlybackground=gray | label text={Play again} color=purple} inputs
    {build a cyan input field with bold text and also a big multi-line text field displaying Import with a gray background over it}
    {col: text text=Import color=gray size=large height=5 | entry color=teal weight=bold} inputs
    {make a text field and make it purple saying Play again}
    {single: entry text={Play again} color=purple} inputs
    {make a stepper with Your name in it with default 3 to the right of a big option button that reads Disable}
    {row: radiobutton text=Disable size=large | spinbox text={Your name} value=3} inputs
    {make me the grey coloured textareoa with "Level" in it bolded text and spacing below 2}
    {single: text text=Level color=gray weight=bold spacing3=2} inputs
    {make me a bolded gray color number field that reads Brightness2 with value 5. put a green colored text area saying Join now with height 4 below}
    {col: spinbox text=Brightness2 color=gray weight=bold value=5 | text text={Join now} color=green height=4} inputs
    {display a button with the word Hello! and make it large with no ttk and add a text editor and make it large labelled Export with a 3 lines tall, scrolls sideways with hscroll beneath}
    {col: button text=Hello! size=large look=classic | text text=Export size=large height=3 xscrollcommand=hscroll} inputs
    {show one teal coloured text area with the text Level with 8 lines, and the text Disable in the color teal after it}
    {row: text text=Level color=teal height=8 | label text=Disable color=teal} inputs
    {show a classic textarea in a orange color that is disabled with height 3 and also Archive painted wite above}
    {col: label text=Archive color=white | text color=orange look=classic height=3 state=disabled} inputs
    {make me a bright purple number box with the word qux that has when invalid calls warnUser with text aligned right in steps of 5 on the right of a number field showing Import in a little size, width 15 with that skips focus with min -10 and max 90 set to 1}
    {row: spinbox text=Import size=small width=15 from=-10 to=90 value=1 takefocus=0 | spinbox text=qux color=purple increment=5 invalidcommand=warnUser justify=right} inputs
    {put gray input field with the label "Confirm", beside it the bolded cyan color button with the word Ahoy}
    {row: entry text=Confirm color=gray | button text=Ahoy color=teal weight=bold} inputs
    {how about a spin box showing Import that has alignment right at 5}
    {single: spinbox text=Import value=5 justify=right} inputs
    {can you make one white color spinbox with the word "Temperature" and also a bold btn in a yellow color with the word Temperature to the left of it}
    {row: button text=Temperature color=yellow weight=bold | spinbox text=Temperature color=white} inputs
    {a text field painted orange with Check out on it and the phrase Score painted pink under that please}
    {col: entry text={Check out} color=orange | label text=Score color=pink} inputs
    {i want to see a stepper that has "Archive" on it 15 chars wide exports the selection with value 1. put the words "Volume2" to the left of it}
    {row: label text=Volume2 | spinbox text=Archive width=15 value=1 exportselection=1} inputs
    {please make the classic button that has qux on it with 15 px padding and highlight color red and put a text editor with the label Temperature on its left}
    {row: text text=Temperature | button text=qux look=classic padding=15 highlightcolor=red} inputs
    {i need one pushbutton that says Tiny in old style right of the bright teal spinbox with Level on it, value 3}
    {row: spinbox text=Level color=teal value=3 | button text=Tiny look=classic} inputs
    {draw a text field with "Disable" on it colored yellow}
    {single: entry text=Disable color=yellow} inputs
    {please make one huge number box that has "Greeting" on it from 1 through 51 in increments of 10 above stepper called Launch}
    {col: spinbox text=Greeting size=large from=1 to=51 increment=10 | spinbox text=Launch} inputs
    {place textbox redaing Enable with a width of 20 next to pushbutton that says Get started, focus outline width 1}
    {row: entry text=Enable width=20 | button text={Get started} highlightthickness=1} inputs
    {draw a spin box colored gray that reads qux, hover background gray with a range of 10 to 19 at 42, on its left a button that has "Next page" on it}
    {row: button text={Next page} | spinbox text=qux color=gray from=10 to=19 value=42 activebackground=gray} inputs
    {draw one button displaying Play again in a giant size and make it white that has highlight bg gray. put a text area with the title Inbox that exports the selection with tabs in the style tabular with 12 rows right under it}
    {col: button text={Play again} color=white size=large highlightbackground=gray | text text=Inbox height=12 exportselection=1 tabstyle=tabular} inputs
    {please make a inactive bright yellow textarea, above that text saying Zoom}
    {col: label text=Zoom | text color=yellow state=disabled} inputs
    {i want a crimson color password field with "Play again" on it and focus border 1}
    {single: entry text={Play again} color=red show=* highlightthickness=1} inputs
    {display a button with the wodr Temperature, greyed out and add the textarea that shows qux with a 4 pixels of vertical padding with height 5 right of it}
    {row: button text=Temperature state=disabled | text text=qux height=5 pady=4} inputs
    {new a no wrap cyan colored txt area called Duplicate. at its right, "Draft"}
    {row: text text=Duplicate color=teal wrap=none | label text=Draft} inputs
    {build the text area in the colar yellow which says Greeting}
    {single: text text=Greeting color=yellow} inputs
    {show me a gray coloured text editor and also bold button which says Sync under}
    {col: text color=gray | button text=Sync weight=bold} inputs
    {i'd like padded pushbutton with text Duplicate that is 10 wide with background yellow and left of that the field with bold text with tex Hello!}
    {row: entry text=Hello! weight=bold | button text=Duplicate color=yellow width=10 padding=12} inputs
    {can you make a push button with the words Launch and aso bright crimson text area showing "Reset" that is 3 lines high to the left of it}
    {row: text text=Reset color=red height=3 | button text=Launch} inputs
    {make me one largae grey coloured spin box between 1 and 101 under one yellow colored button Enable pleasse}
    {col: button text=Enable color=yellow | spinbox color=gray size=large from=1 to=101} inputs
    {build the violet coloured input box reading Join now with pushbutton that reads Show more with extra padding with background color blue under it}
    {col: entry text={Join now} color=purple | button text={Show more} color=blue padding=20} inputs
    {create a violet number field that has "Orders" on it, and a pink colored push button with a bolded font called "Disable" under that}
    {col: spinbox text=Orders color=purple | button text=Disable color=pink weight=bold} inputs
    {i'd like a blue colored text area reading Notes, classic with height 5 and text saying foobar at the bottom}
    {col: text text=Notes color=blue look=classic height=5 | label text=foobar} inputs
    {make me one bolded multiline text box reading Orders that is disabled set grid and horizontal pad 16. above it, the word Exit please}
    {col: label text=Exit | text text=Orders weight=bold height=5 state=disabled padx=16 setgrid=1} inputs
    {let me have a crimson text editor labelled Tiny 8 lines tall. add Notes down below}
    {col: text text=Tiny color=red height=8 | label text=Notes} inputs
    {draw one pushbutton with text "Zoom" with background color yellow under one greyed out giant password field labelled Reset with does not export the selection}
    {col: entry text=Reset size=large show=* state=disabled exportselection=0 | button text=Zoom color=yellow} inputs
    {add a textarea naamed Volume2}
    {single: text text=Volume2} inputs
    {draw a bright pink multiline text box marked Draft with 3 rows}
    {single: text text=Draft color=pink height=3} inputs
    {could you create a radio that reads Finish. put a classic black coloured multi-line text box on top}
    {col: text color=black look=classic height=5 | radiobutton text=Finish} inputs
    {build bright crimson number input reading Small and spin button color white, value 10, and one pushbutton reading "Level" underneath it}
    {col: spinbox text=Small color=red value=10 buttonbackground=white | button text=Level} inputs
    {new the text editor displaying Recent, 4 lines}
    {single: text text=Recent height=4} inputs
    {add the bolded spin box Notes with background color gray with arrow relief raised between 1 and 11 in steps of 2. also one checkbutton with the words "Sync" in bolded font alongside it}
    {row: spinbox text=Notes color=gray weight=bold from=1 to=11 increment=2 buttonuprelief=raised | checkbutton text=Sync weight=bold} inputs
    {how about a spinnee Small and auto-repeat delay 500 with min 10 and max 19 step 10 at 42 and put the caption "Archive" in a pink color to its left}
    {row: label text=Archive color=pink | spinbox text=Small from=10 to=19 increment=10 value=42 repeatdelay=500} inputs
    {render a entry, and the word "Next page" colored cyan to the left}
    {row: label text={Next page} color=teal | entry} inputs
    {make me checkbox Green light and a text area reading Orders beneath it please}
    {col: checkbutton text={Green light} | text text=Orders} inputs
    {show me multiline input that says Inbox, and a text label with the words Feedback below that}
    {col: text text=Inbox height=5 | label text=Feedback} inputs
    {please make the words Proceed that is green unedr a text field small size that is red with text "Feedback"}
    {col: entry text=Feedback color=red size=small | label text=Proceed color=green} inputs
    {make a window with the number field in a brown color saying Black box with value 10. put some text Favorites on top of it}
    {col: label text=Favorites | spinbox text={Black box} color=brown value=10} inputs
    {draw the combobox with text "Enable" with choices Red, Green and Blue belwo button saying Launch that has delay before repeat 500}
    {col: button text=Launch repeatdelay=500 | combobox text=Enable values={Red Green Blue}} choices
    {make a window with a purple coloured pushbutton with caption Score, not clickable with hover foreground red under a check box with text Small that is disabled}
    {col: checkbutton text=Small state=disabled | button text=Score color=purple state=disabled activeforeground=red} choices
    {a blue coloured scrolling list saying Open file with values Red, Green and Blue}
    {single: listbox text={Open file} color=blue values={Red Green Blue}} choices
    {show a pinok coloured listbox with Duplicate written on it with values Small, Medium and Large above a bolded select box labeled Hello! and not enabled with options Small, Medium and Large}
    {col: listbox text=Duplicate color=pink values={Small Medium Large} | combobox text=Hello! weight=bold values={Small Medium Large} state=disabled} choices
    {let me have a dropdown with Draft written on it on the left of the scale with the label Small}
    {row: combobox text=Draft | scale text=Small} choices
    {show one wide password textbox with Import in it painted blue and a bolded drop down that is giant that has validates on key with post command refreshChoices with values Small, Medium and Large under}
    {col: entry text=Import color=blue show=* width=30 | combobox size=large weight=bold values={Small Medium Large} postcommand=refreshChoices validate=key} choices
    {i want tick box which says "Your name" that is inactive with a range slider with the title Count left of it}
    {row: scale text=Count | checkbutton text={Your name} state=disabled} choices
    {give me a check box, orange Exit and at its left the caption Join now}
    {row: label text={Join now} | checkbutton text=Exit color=orange} choices
    {show me the btn reading "Show more" with image on the none. also pink coloured checkbox labelled "Get started" width 15 under}
    {col: button text={Show more} compound=none | checkbutton text={Get started} color=pink width=15} choices
    {build a yellow colored number field in bold that shows "Zoom" with set to state disabled step 2 and alongside a yellow colored listbox displaying Temperature that is disabled with values Red, Green and Blue}
    {row: spinbox text=Zoom color=yellow weight=bold increment=2 state=disabled | listbox text=Temperature color=yellow values={Red Green Blue} state=disabled} choices
    {can you makse a combo box with Export written on it that is 40 wide, push button saying "Disable" with hover foreground white on top}
    {col: button text=Disable activeforeground=white | combobox text=Export width=40} choices
    {generate a big select box showing Sync with values Small, Medium and Large on the right of a range slider labelled Zoom and make it tiny heavy text}
    {row: scale text=Zoom size=small weight=bold | combobox text=Sync size=large values={Small Medium Large}} choices
    {i'd like a cyan colored check box in a tiny size with the title Rename, disabled over a choice box in grene labelled Ahoy, disabled with choices Small, Medium and Large}
    {col: checkbutton text=Rename color=teal size=small state=disabled | combobox text=Ahoy color=green values={Small Medium Large} state=disabled} choices
    {large combobox showing Proceed. put the caption baz in a black color on the left please}
    {row: label text=baz color=black | combobox text=Proceed size=large} choices
    {make me one listbox that has "Check out" on it painted orange with values Small, Medium and Large please}
    {single: listbox text={Check out} color=orange values={Small Medium Large}} choices
    {add a grayed out green color list box that has Export on it then text saying Exit below that}
    {col: listbox text=Export color=green state=disabled | label text=Exit} choices
    {generate a bolded listbox colored pink titled "Count" with options Red, Green and Blue. also the phrase Hello! in violet at the bottom}
    {col: listbox text=Count color=pink weight=bold values={Red Green Blue} | label text=Hello! color=purple} choices
    {let me have a listbox labelled "Accept?" above a button which says Score}
    {col: listbox text=Accept? | button text=Score} choices
    {create a password field with Keep me posted written on it in a gray color and also a brown color checkbox that has Sync on it below it}
    {col: entry text={Keep me posted} color=gray show=* | checkbutton text=Sync color=brown} choices
    {make a window with a button labelled Rename and put an option button with Check out in it make it pink with showing the variable status left of it}
    {row: radiobutton text={Check out} color=pink textvariable=status | button text=Rename} choices
    {draw a radio button named "Exit" plus the caption "Accept?" at the bottom}
    {col: radiobutton text=Exit | label text=Accept?} choices
    {i want to see a slider with the title "Duplicate". also a radioburtton with the text Finish to the right of it}
    {row: scale text=Duplicate | radiobutton text=Finish} choices
    {create a radio showing "Volume2" and make it large}
    {single: radiobutton text=Volume2 size=large} choices
    {make me textbox called "Draft" and to its right one big dropdown list with the text Score with values Low and High please}
    {row: entry text=Draft | combobox text=Score size=large values={Low High}} choices
    {listbox displaying Recent with a violet background, width 30}
    {single: listbox text=Recent color=purple width=30} choices
    {can you makne a checkbox. right under it, text saying Archive}
    {col: checkbutton | label text=Archive} choices
    {create the disabled spinner with the label Draft with teal color and justify right, one big option button bold text with foobar written on it that has built-in bitmap warning below that}
    {col: spinbox text=Draft color=teal state=disabled justify=right | radiobutton text=foobar size=large weight=bold bitmap=warning} choices
    {build a disabled checkbutton that reads "Tiny" make it brown aliongside bolded button with text Proceed that has a width of 8}
    {row: checkbutton text=Tiny color=brown state=disabled | button text=Proceed weight=bold width=8} choices
    {let me have one large bright cyan textbox with text Archive just below a dropdown labelled zork painted brown with choices Low and High}
    {col: combobox text=zork color=brown values={Low High} | entry text=Archive color=teal size=large} choices
    {generate a tick box labeled "Duplicate". on its let, the text "Orders"}
    {row: label text=Orders | checkbutton text=Duplicate} choices
    {make me one grey color combobox labeled Zoom with values Small, Medium and Large please}
    {single: combobox text=Zoom color=gray values={Small Medium Large}} choices
    {place a button with caption Finish painted red on top of a checkbox}
    {col: button text=Finish color=red | checkbutton} choices
    {render a dropdown that is crimson named Green light. also one pushbutton colored pink with caption "Orders" on the left}
    {row: button text=Orders color=pink | combobox text={Green light} color=red} choices
    {create a radio button which says zork that has alignment center, a width of 12. also the range slider named Toggle and cursor shape xterm below that}
    {col: radiobutton text=zork width=12 justify=center | scale text=Toggle cursor=xterm} choices
    {place scorlling list bolded text with the text qux with options Red, Green and Blue. also a dropdown colored cyan saying Accept? on top of that}
    {col: combobox text=Accept? color=teal | listbox text=qux weight=bold values={Red Green Blue}} choices
    {i want a green color option button marked Get started. also some text Enable on its left}
    {row: label text=Enable | radiobutton text={Get started} color=green} choices
    {can you make the choice box Finish that has validation on all and a width of 10 with choices Low and High}
    {single: combobox text=Finish width=10 values={Low High} validate=all} choices
    {we need the choice box "Connect" with choices Small, Medium and Large. put the captioin Launch under it}
    {col: combobox text=Connect values={Small Medium Large} | label text=Launch} choices
    {could you create the check box with Count on it. also a checkbox that has "Exit" on it over it}
    {col: checkbutton text=Exit | checkbutton text=Count} choices
    {render the words Finish in white. add one pink coloure radio with the title qux left of that}
    {row: radiobutton text=qux color=pink | label text=Finish color=white} choices
    {place a scrolling list that reads Open file in the color crimson with options Red, Green and Blue right of text field reading Proceed}
    {row: entry text=Proceed | listbox text={Open file} color=red values={Red Green Blue}} choices
    {give me one white coloured choice box saying Score and make it tiny with values Red, Green and Blue on top of spinner with the title Greeting in increments of 2 with default 7}
    {col: combobox text=Score color=white size=small values={Red Green Blue} | spinbox text=Greeting increment=2 value=7} choices
    {create a heavy drop down with Export on it with choices Small, Medium and Large. add Zoom beneath it}
    {col: combobox text=Export weight=bold values={Small Medium Large} | label text=Zoom} choices
    {place the caption Recent colored gray. under, one checkbutton with bold text called "foobar"}
    {col: label text=Recent color=gray | checkbutton text=foobar weight=bold} choices
    {a purple colored select box that reads Ahoy and of class Tool}
    {single: combobox text=Ahoy color=purple class=Tool} choices
    {give me a classic checkbox with the words Hello! on top of a poush button that is small that shows Volume2 and underline at 1}
    {col: checkbutton text=Hello! look=classic | button text=Volume2 size=small underline=1} choices
    {we need one gray color button with Count in it on top of a purple coloured listbox giant size Small and not enabled with options Small, Medium and Large}
    {col: button text=Count color=gray | listbox text=Small color=purple size=large values={Small Medium Large} state=disabled} choices
    {make a window with one bright teal scrolling list labelled "Get started" with values Low and High just below a small scrolling list with Green light in it}
    {col: listbox text={Green light} size=small | listbox text={Get started} color=teal values={Low High}} choices
    {we need a button named "Duplicate", left of it the purple color radio marked "Hello!" with image when checked tick with horizontal pad 4}
    {row: radiobutton text=Hello! color=purple padx=4 selectimage=tick | button text=Duplicate} choices
    {i want to see one radio button and make it crimson}
    {single: radiobutton color=red} choices
    {render one blue color progress meter called Open file set to 30 and a disabled button titled Brightness2 underneath}
    {col: progressbar text={Open file} color=blue value=30 | button text=Brightness2 state=disabled} ranges
    {render the button labeled Black box then a bolded white coloured progressbar labelled "Temperature" over that}
    {col: progressbar text=Temperature color=white weight=bold | button text={Black box}} ranges
    {can you make a bright orange scale with text Green light ranging from 0 to 50, value 30}
    {single: scale text={Green light} color=orange from=0 to=50 value=30} ranges
    {can you make a bold list box reading Ahoy and on the left a range slider with the title Count}
    {row: scale text=Count | listbox text=Ahoy weight=bold} ranges
    {add one bold yellow coloured number field which says "Zoom" with set to state disabled step 2 and add one wide yellow colored progress indicator with caption Temperature set to 30 on its right}
    {row: spinbox text=Zoom color=yellow weight=bold increment=2 state=disabled | progressbar text=Temperature color=yellow width=30 value=30} ranges
    {the scale showing Small with default 10 jrust below button marked Draft and wrap width 200 please}
    {col: button text=Draft wraplength=200 | scale text=Small value=10} ranges
    {make a window with a btn that says zork in a giant size with repeats every 50 up above the big progress indictaor with Tiny on it at 30}
    {col: button text=zork size=large repeatinterval=50 | progressbar text=Tiny size=large value=30} ranges
    {make a window with a progressbar with the words Connect, white. also the words Green light to the left of it}
    {row: label text={Green light} | progressbar text=Connect color=white} ranges
    {can you make a inactive classic bold range slider which says Disable that is blue}
    {single: scale text=Disable color=blue weight=bold look=classic state=disabled} ranges
    {place a progressbaer that shows Finish with red color, value 50 on top of one entry saying Mute}
    {col: progressbar text=Finish color=red value=50 | entry text=Mute} ranges
    {a label with a brown background showing Small underneath range slider with a pink background named Check out with lowest value 0 please}
    {col: scale text={Check out} color=pink from=0 | label text=Small color=brown} ranges
    {white colored btn with Import written on it, on top of it a scale with Temperature in it with a range of 10 to 210, value 30 please}
    {col: scale text=Temperature from=10 to=210 value=30 | button text=Import color=white} ranges
    {add a progress bar and make it teal labelled Small, max value 50}
    {single: progressbar text=Small color=teal maximum=50} ranges
    {please make a range slider called Username2 with the style Accent.TButton ranging from 10 to 110 below a radio button with the word "Next page"}
    {col: radiobutton text={Next page} | scale text=Username2 from=10 to=110 style=Accent.TButton} ranges
    {create a range slider that is gray}
    {single: scale color=gray} ranges
    {create a progress bar. also a padded bright violet radio with text Inbox below it}
    {col: progressbar | radiobutton text=Inbox color=purple padding=12} ranges
    {display progress meter named Favorites with value 30 and the caption Mute beneath it}
    {col: progressbar text=Favorites value=30 | label text=Mute} ranges
    {can you make a btn, green with Tiny in it in classic style. also a scale with page step 25 from -50 to 150 down below}
    {col: button text=Tiny color=green look=classic | scale from=-50 to=150 bigincrement=25} ranges
    {show one grayed out button reading Export with width 40 with pady 8 and the purple loading bar that is big reading "foobar" down below}
    {col: button text=Export width=40 state=disabled pady=8 | progressbar text=foobar color=purple size=large} ranges
    {create a progressbar with the text qux with at phase 3}
    {single: progressbar text=qux phase=3} ranges
    {i'd like a bolded progressbar with the text Recent. add a teal colored pushbutton displaying Confirm under}
    {col: progressbar text=Recent weight=bold | button text=Confirm color=teal} ranges
    {make me one cyan color slider labelled Volume2 with repeat every 100 and minimum 1}
    {single: scale text=Volume2 color=teal from=1 repeatinterval=100} ranges
    {build the range slider reading zork and ttk style Accent.TButton that has precision of 2 set to 30 on top of a spinbox with a bold font with text "Black box" with a range of -10 to 89}
    {col: scale text=zork value=30 digits=2 style=Accent.TButton | spinbox text={Black box} weight=bold from=-10 to=89} ranges
    {could you create one listbox with text Brightness2 with options Low and High plus a progress indicator with a violet background that has "Count" on it with default 25 below}
    {col: listbox text=Brightness2 values={Low High} | progressbar text=Count color=purple value=25} ranges
    {mock up the text Finish with white color ove the pink coloured scale that shows qux}
    {col: label text=Finish color=white | scale text=qux color=pink} ranges
    {i want a pink colored text box showing "Show more" above a little gray colored slider that reads Small}
    {col: entry text={Show more} color=pink | scale text=Small color=gray size=small} ranges
    {give me one progress meter named Greeting make it brown, mode determinate starting at 75 and maximum 500}
    {single: progressbar text=Greeting color=brown value=75 mode=determinate maximum=500} ranges
    {render a giant scale tilted "Export" ranging from 0 to 200 at 30 up above a field with "Disable" in it which is grayed out}
    {col: scale text=Export size=large from=0 to=200 value=30 | entry text=Disable state=disabled} ranges
    {we need a large heavy bright orange progress meter that shows Count starting at 10 and the text Enable under the first one}
    {col: progressbar text=Count color=orange size=large weight=bold value=10 | label text=Enable} ranges
    {a black color spinbox displaying "Launch" above loading bar titled Rename please}
    {col: spinbox text=Launch color=black | progressbar text=Rename} ranges
    {new the range slider labeled Brightness2}
    {single: scale text=Brightness2} ranges
    {show one bolded black color loading bar with the text "Mute" starting at 75. at its left, the phrase Finish, teal}
    {row: label text=Finish color=teal | progressbar text=Mute color=black weight=bold value=75} ranges
    {put a progress indicator with Finish written on it and state variable choice set to 10 with maximum of 100 then caption in bolded font underneath}
    {col: progressbar text=Finish value=10 maximum=100 variable=choice | label weight=bold} ranges
    {i need the red color loading bar with text Proceed, ttk style Toolbutton that has out of a maximum of 50, beneath the text Launch make it grey}
    {col: progressbar text=Proceed color=red maximum=50 style=Toolbutton | label text=Launch color=gray} ranges
    {new a bright crimson slider. also a gray colored scrolling list titled Ahoy giant size and in the font Courier 14 and select mode single with values Small, Medium and Large under}
    {col: scale color=red | listbox text=Ahoy color=gray size=large values={Small Medium Large} font={Courier 14} selectmode=single} ranges
    {i need a bold cyan btn that says Launch. put slider labelled Username2 with bold text with min 10 and max 110 with default 75 beside}
    {row: button text=Launch color=teal weight=bold | scale text=Username2 weight=bold from=10 to=110 value=75} ranges
    {i'd lkie a bright purple range slider which says "Open file" with a 1 pixel wide border with pointer hand2 with default 30 on top of a checkbox with caption Play again}
    {col: scale text={Open file} color=purple value=30 borderwidth=1 cursor=hand2 | checkbutton text={Play again}} ranges
    {i need a range slider titled Join now that is black ranging from 0 to 100, value 10}
    {single: scale text={Join now} color=black from=0 to=100 value=10} ranges
    {display the bright brown slider named Open file from 10 through 60 beneath the button with Score in it}
    {col: button text=Score | scale text={Open file} color=brown from=10 to=60} ranges
    {we need a progressbar marked Tiny that has oriented horizontal and max value 100 and the words Brightness2 below it}
    {col: progressbar text=Tiny maximum=100 | label text=Brightness2} ranges
    {display greyed out bold pink spinbox Notes that is tiny, and one slider with text Rename that has digit count 4 from 10 to 110 with value 25 above}
    {col: scale text=Rename from=10 to=110 value=25 digits=4 | spinbox text=Notes color=pink size=small weight=bold state=disabled} ranges
    {render a bold scale with Get started on it with unfocused highlight color blue with set in Courier 14 with default 50 and the black colored button which says Sync with image placed left beneath it}
    {col: scale text={Get started} weight=bold value=50 font={Courier 14} highlightbackground=blue | button text=Sync color=black compound=left} ranges
    {give me a little yellow color button and auto repeat delay 500 to the lefst of heavy range slider that says Orders with background color blue, hover cursor xterm with value 50}
    {row: button color=yellow size=small repeatdelay=500 | scale text=Orders color=blue weight=bold value=50 cursor=xterm} ranges
    {new the word Sign out. also progress bar with captieon "Small", state variable mode that takes focus on the left}
    {row: progressbar text=Small takefocus=1 variable=mode | label text={Sign out}} ranges
    {a pink coloured loading bar labelled Brightness2, value 30}
    {single: progressbar text=Brightness2 color=pink value=30} ranges
    {make a little range slider with the title Exit, value 50. alongside it, the word "Draft" make it orange}
    {row: scale text=Exit size=small value=50 | label text=Draft color=orange} ranges
    {mock up one progress meter labelld Show more with a red background}
    {single: progressbar text={Show more} color=red} ranges
    {can you make the yellow coloured range slider "Sign out"}
    {single: scale text={Sign out} color=yellow} ranges
    {make me a scale that is small labelled "Open file" please}
    {single: scale text={Open file} size=small} ranges
    {give me a slider with the title Export, red from -50 to -40}
    {single: scale text=Export color=red from=-50 to=-40} ranges
    {make me the labelframe "Enable", and a small frame titled Import that is black underneath it}
    {col: labelframe text=Enable | frame text=Import color=black size=small} containers
    {new a yellow separator reading Sign out with a text area saying "Enable" below it}
    {col: separator text={Sign out} color=yellow | text text=Enable} containers
    {make me a frame displaying Zoom make it green with highlight color orange and put a blue colored empty frame named Tiny below that please}
    {col: frame text=Zoom color=green highlightcolor=orange | frame text=Tiny color=blue} containers
    {new btn reading "Tiny" above a cyan divider line called Mute with orientation of horizontal}
    {col: button text=Tiny | separator text=Mute color=teal} containers
    {place text area and make it purple with Favorites written on it right under the frame that reads Draft}
    {col: frame text=Draft | text text=Favorites color=purple} containers
    {let me have the orange colored separator line with the title "Exit" can take focus with the style Big.TLabel right of a button caleld Keep me posted with no focus}
    {row: button text={Keep me posted} takefocus=0 | separator text=Exit color=orange style=Big.TLabel takefocus=1} containers
    {i want to see gray color empty frame called "Recent" and also a gray button showing "Notes" under}
    {col: frame text=Recent color=gray | button text=Notes color=gray} containers
    {generate one pushbutton with the text "Open file" and add a labeled frame called Import above it}
    {col: labelframe text=Import | button text={Open file}} containers
    {a frame in a orange color which says "Check out", the phrase foobar on the left}
    {row: label text=foobar | frame text={Check out} color=orange} containers
    {a green coloured frame with Join now written on it, the phrase foobar alongside please}
    {row: frame text={Join now} color=green | label text=foobar} containers
    {mock up a separator painted grey with the words Count with a slider called "Exit" from -50 through 50 above it}
    {col: scale text=Exit from=-50 to=50 | separator text=Count color=gray} containers
    {the labeled frame that reads "Export"}
    {single: labelframe text=Export} containers
    {display a group box that shows Show more, grey and the font Helvetica}
    {single: labelframe text={Show more} color=gray font=Helvetica} containers
    {a fieldset that shows Finish make it crimson width 8, padding 8 above a grooved scale "Feedback" with crimson color, greyed out}
    {col: labelframe text=Finish color=red width=8 padding=8 | scale text=Feedback color=red state=disabled relief=groove} containers
    {could you create the crimson coloured frame labelled Green light}
    {single: frame text={Green light} color=red} containers
    {build a brown color multi-line text field with the text "Archive" with a frame that has qux on it embedding an app beneath it}
    {col: text text=Archive color=brown height=5 | frame text=qux container=1} containers
    {build the giant blue separator line reading Mute}
    {single: separator text=Mute color=blue size=large} containers
    {mock up a bolded separator in the color red that says Small}
    {single: separator text=Small color=red weight=bold} containers
    {let me have the bright violet separator line with "Count" on it. also the text "baz" on its right}
    {row: separator text=Count color=purple | label text=baz} containers
    {how about a separator named Your name in a mini size}
    {single: separator text={Your name} size=small} containers
    {please make a fieldset that is tiny painted white saying Score with title widget heading, below it a list box with caption Greeting}
    {col: labelframe text=Score color=white size=small labelwidget=heading | listbox text=Greeting} containers
    {a panel that says Export in heavy plus the text Mute that is blue alongside it}
    {row: frame text=Export weight=bold | label text=Mute color=blue} containers
    {let me have a empty frame which says Recent. also the words Sync on the left}
    {row: label text=Sync | frame text=Recent} containers
    {i neoed label frame marked "Favorites" with a 8 px vertical padding}
    {single: labelframe text=Favorites pady=8} containers
    {let me have push button that reads Sign out right of a black coror frame marked Ahoy, pady 4}
    {row: frame text=Ahoy color=black pady=4 | button text={Sign out}} containers
    {put a frame, green showing Username2 with using style Heading.TLabel with padding x 16. also text sayitg Draft at the bottom}
    {col: frame text=Username2 color=green padx=16 style=Heading.TLabel | label text=Draft} containers
    {please make a labeled frame called Count}
    {single: labelframe text=Count} containers
    {mock up a gray colored label with Count on it below a giant separator make it purple called Small}
    {col: separator text=Small color=purple size=large | label text=Count color=gray} containers
    {i want the empty frame which says Get started}
    {single: frame text={Get started}} containers
    {build a radiobutton with the word Exit with extra padding, and a divider line with caption Play again beside}
    {row: radiobutton text=Exit padding=20 | separator text={Play again}} containers
    {new a separator line in a mini size labeled Rename}
    {single: separator text=Rename size=small} containers
    {can you make the button, greyed out. add a classic separator with Tiny in it with cursor shape xterm left of it}
    {row: separator text=Tiny look=classic cursor=xterm | button state=disabled} containers
    {i want one teal coloured fieldset marked "Reset" in old style and add progress bar with caption Small in bold font to the left of it}
    {row: progressbar text=Small weight=bold | labelframe text=Reset color=teal look=classic} containers
    {draw a crimson coloured frame reading Confirm then the small push button reading Confirm above that}
    {col: button text=Confirm size=small | frame text=Confirm color=red} containers
    {let me have a labeled frame giant size make it green that shows Show more. also the word Score beneath it}
    {col: labelframe text={Show more} color=green size=large | label text=Score} containers
    {put one separator line with the tex Disable just below a bolded checkbox}
    {col: checkbutton weight=bold | separator text=Disable} containers
    {create a grey color frame that is big that reads Tiny with width 15 with the phrase Join now under that}
    {col: frame text=Tiny color=gray size=large width=15 | label text={Join now}} containers
    {can you make frame in green with the title Join now, visual default right of a group box labeled "Recent"}
    {row: labelframe text=Recent | frame text={Join now} color=green visual=default} containers
    {build a cromson color button with Confirm in it to the right of a frame with the words Launch with no container, color map new}
    {row: frame text=Launch colormap=new container=0 | button text=Confirm color=red} containers
    {mock up a brown colored textbox in bold, disabled and background when read only white on top of a small group box that has Accept? on it with captioned by the widget title}
    {col: entry color=brown weight=bold state=disabled readonlybackground=white | labelframe text=Accept? size=small labelwidget=title} containers
    {we need caption with Greeting on it and icon star and put a frame thrt has Keep me posted on it with vertical padding 2 beneath}
    {col: label text=Greeting image=star | frame text={Keep me posted} pady=2} containers
    {please make the black empty frame which says Next page}
    {single: frame text={Next page} color=black} containers
    {i want to see a frame and make it pink marked "Duplicate" and also the caption Keep me posted in a gray color underneath}
    {col: frame text=Duplicate color=pink | label text={Keep me posted} color=gray} containers
    {display a yellow colored group box with caption "Archive" and make it tiny}
    {single: labelframe text=Archive color=yellow size=small} containers
    {could you create a separator line that is giant with the text Play again, classic look with class name Fancy}
    {single: separator text={Play again} size=large look=classic class=Fancy} containers
    {place the fieldset giant size in green that reads Orders. also progress meter labelled Export with max value 500 over that}
    {col: progressbar text=Export maximum=500 | labelframe text=Orders color=green size=large} containers
    {i want the blue colored laibeled frame that says "Rename" with a width of 20. also the phrase "Toggle" below it}
    {col: labelframe text=Rename color=blue width=20 | label text=Toggle} containers
    {could you create a push button with caption Score with a 2 pixel border and also a divider which says Favorites with class MyButton up above}
    {col: separator text=Favorites class=MyButton | button text=Score borderwidth=2} containers
    {the phrase "Brightness2" make it yellow. add bright brown separator line with caption "Get started" and the cursor watch under it please}
    {col: label text=Brightness2 color=yellow | separator text={Get started} color=brown cursor=watch} containers
    {how about a fieldset marked Open file. add the words zork beneath it}
    {col: labelframe text={Open file} | label text=zork} containers
}
