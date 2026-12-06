# SPDX-License-Identifier: MIT
#
# The second fresh test set of text to UI: 100 hand-written requests with
# the canonical string of the gold program of each. They were written
# and committed before any parser ran on them, when the first fresh set
# (freshset.tcl) became a set for fixes. No train run and no change of a
# parser reads them. "eval -set fresh2" prints only the count unless
# "-fails fresh2" is given. The gold "unsupported" means that the parser
# must say that it cannot make the request.

set freshset2 {
    {a button labeled Refresh}
    {single: button text=Refresh}
    {make a teal button with the words Book now}
    {single: button text={Book now} color=teal}
    {a small label that reads Version 3}
    {single: label text={Version 3} size=small}
    {an input field for the city}
    {single: entry text=city}
    {a slider called Zoom}
    {single: scale text=Zoom}
    {checkbox: Send me news}
    {single: checkbutton text={Send me news}}
    {a radio button that says Monthly}
    {single: radiobutton text=Monthly}
    {a huge red label saying STOP}
    {single: label text=STOP color=red size=large}
    {a bold button that says Pay}
    {single: button text=Pay weight=bold}
    {a white button with the text Light mode}
    {single: button text={Light mode} color=white}
    {give me a brown label Coffee}
    {single: label text=Coffee color=brown}
    {I want a little purple checkbox called Night shift}
    {single: checkbutton text={Night shift} color=purple size=small}
    {a pink Like button}
    {single: button text=Like color=pink}
    {a gray Skip button}
    {single: button text=Skip color=gray}
    {a big yellow Warning label}
    {single: label text=Warning color=yellow size=large}
    {the text Thanks for reading}
    {single: label text={Thanks for reading}}
    {the words "Coming soon" in orange}
    {single: label text={Coming soon} color=orange}
    {a text box that says Type here}
    {single: entry text={Type here}}
    {a slider with the label Speed, in blue}
    {single: scale text=Speed color=blue}
    {a radio button "Yearly" in bold}
    {single: radiobutton text=Yearly weight=bold}
    {a button reading Upload photo and a label reading No file under it}
    {col: button text={Upload photo} | label text={No file}}
    {a label Username with an entry to its right}
    {row: label text=Username | entry}
    {a field for the email with a button Join to the right}
    {row: entry text=email | button text=Join}
    {a green Accept button next to a red Reject button}
    {row: button text=Accept color=green | button text=Reject color=red}
    {a slider Bass above a slider Treble}
    {col: scale text=Bass | scale text=Treble}
    {a checkbox Wi-Fi and below it a checkbox Bluetooth}
    {col: checkbutton text=Wi-Fi | checkbutton text=Bluetooth}
    {put a label Score: 0 over a button New game}
    {col: label text={Score: 0} | button text={New game}}
    {a button Previous to the left of a button Next}
    {row: button text=Previous | button text=Next}
    {a big title Welcome back and a small label Sign in to continue under it}
    {col: label text={Welcome back} size=large | label text={Sign in to continue} size=small}
    {a radio button Card beside a radio button Cash}
    {row: radiobutton text=Card | radiobutton text=Cash}
    {an orange slider with a label Heat on its left}
    {row: label text=Heat | scale color=orange}
    {a bold label Total and a label $42 to its right}
    {row: label text=Total weight=bold | label text=$42}
    {a blue Search button below a text field}
    {col: entry | button text=Search color=blue}
    {a white label on top of a black button that says Dark}
    {col: label color=white | button text=Dark color=black}
    {make a tiny checkbox Keep me signed in under a big Log in button}
    {col: button text={Log in} size=large | checkbutton text={Keep me signed in} size=small}
    {a purple Help label next to a gray Close button}
    {row: label text=Help color=purple | button text=Close color=gray}
    {a teal entry with Search notes in it}
    {single: entry text={Search notes} color=teal}
    {a button that says Green}
    {single: button text=Green}
    {a label with the text Big news}
    {single: label text={Big news}}
    {a checkbox called Bold}
    {single: checkbutton text=Bold}
    {a button Small print}
    {single: button text={Small print}}
    {a red button that says "Do not press"}
    {single: button text={Do not press} color=red}
    {a slider for Brightness}
    {single: scale text=Brightness}
    {an entry for a phone number}
    {single: entry text={phone number}}
    {a label: Step 2 of 4}
    {single: label text={Step 2 of 4}}
    {two checkboxes}
    {col: checkbutton | checkbutton}
    {two green buttons side by side}
    {row: button color=green | button color=green}
    {a pair of sliders}
    {col: scale | scale}
    {three labels}
    unsupported
    {a grid of buttons}
    unsupported
    {a navbar with links}
    unsupported
    {a dropdown menu}
    unsupported
    {an image of a cat}
    unsupported
    {can you put a button that says Next step please}
    {single: button text={Next step}}
    {hey, make a big orange Order button}
    {single: button text=Order color=orange size=large}
    {just a label saying Hi there}
    {single: label text={Hi there}}
    {a buttn that says Save draft}
    {single: button text={Save draft}}
    {a chekbox called Mute}
    {single: checkbutton text=Mute}
    {a sldier named Volume}
    {single: scale text=Volume}
    {a lable with the text Offline in grey}
    {single: label text=Offline color=gray}
    {a radio buton for Express}
    {single: radiobutton text=Express}
    {a tiny bold label FAQ}
    {single: label text=FAQ size=small weight=bold}
    {a large bold blue button Start trial}
    {single: button text={Start trial} color=blue size=large weight=bold}
    {a crimson label Error and a button Retry beneath it}
    {col: label text=Error color=red | button text=Retry}
    {a violet radio button Dark theme right of a radio button Light theme}
    {row: radiobutton text={Light theme} | radiobutton text={Dark theme} color=purple}
    {a cyan checkbox Notify me with a label Daily under it}
    {col: checkbutton text={Notify me} color=teal | label text=Daily}
    {a text field Name and a text field Email below}
    {col: entry text=Name | entry text=Email}
    {a label "Choose a plan" above a radio button "Basic"}
    {col: label text={Choose a plan} | radiobutton text=Basic}
    {a button with OK on it and next to it a button with Cancel on it}
    {row: button text=OK | button text=Cancel}
    {a yellow slider called Gain and a label 50% beside it}
    {row: scale text=Gain color=yellow | label text=50%}
    {a small entry with a big Go button to its right}
    {row: entry size=small | button text=Go size=large}
    {a label that says Saved with a green color}
    {single: label text=Saved color=green}
    {a button colored pink with the text Love it}
    {single: button text={Love it} color=pink}
    {a heavy label Menu}
    {single: label text=Menu weight=bold}
    {a slider that is black}
    {single: scale color=black}
    {an input box labelled Code}
    {single: entry text=Code}
    {a gray label Last seen today}
    {single: label text={Last seen today} color=gray}
    {a button Open settings below a label Preferences}
    {col: label text=Preferences | button text={Open settings}}
    {a checkbox Remember this device, and a button Continue under that}
    {col: checkbutton text={Remember this device} | button text=Continue}
    {I need a red Delete account button}
    {single: button text={Delete account} color=red}
    {show a little Undo button}
    {single: button text=Undo size=small}
    {a blue Share button with small text Copied below it}
    {col: button text=Share color=blue | label text=Copied size=small}
    {a radio button Fast and to its left a radio button Slow}
    {row: radiobutton text=Slow | radiobutton text=Fast}
    {a label Status: online in green}
    {single: label text={Status: online} color=green}
    {an entry for the password with a Show button beside it}
    {row: entry text=password | button text=Show}
    {a big Play button}
    {single: button text=Play size=large}
    {a slider labeled Opacity under a slider labeled Size}
    {col: scale text=Size | scale text=Opacity}
    {a white checkbox Agree}
    {single: checkbutton text=Agree color=white}
    {a button "Next page"}
    {single: button text={Next page}}
    {make a label Hello and make it bold and blue}
    {single: label text=Hello color=blue weight=bold}
    {a green checkbox Auto save}
    {single: checkbutton text={Auto save} color=green}
    {a small gray button More}
    {single: button text=More color=gray size=small}
    {a label Loading... in purple}
    {single: label text=Loading... color=purple}
    {a text field Search with a label Find above it}
    {col: label text=Find | entry text=Search}
    {a blue slider with a red label Max to its right}
    {row: scale color=blue | label text=Max color=red}
    {please show the text Goodbye in bold}
    {single: label text=Goodbye weight=bold}
    {a button Send and a button Discard below}
    {col: button text=Send | button text=Discard}
    {a big radio button Yes}
    {single: radiobutton text=Yes size=large}
    {an orange entry}
    {single: entry color=orange}
    {a label Tip: press Enter under a text field}
    {col: entry | label text={Tip: press Enter}}
}
