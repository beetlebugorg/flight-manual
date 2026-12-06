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
}
