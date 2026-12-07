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
}
