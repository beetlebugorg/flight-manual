# SPDX-License-Identifier: MIT
#
# The fresh test set of text to UI: 100 hand-written requests with the
# canonical string of the gold program of each. They were written and
# committed before any parser ran on them, after the 52 requests of
# handset.tcl. No train run and no change of a parser reads them. A
# change that a failure here motivates needs a new fresh set.

set freshset {
    {a button that says OK}
    {single: button text=OK}
    {make a green Save button}
    {single: button text=Save color=green}
    {a label saying Hello, world}
    {single: label text={Hello, world}}
    {i need a text box for the user name}
    {single: entry text={user name}}
    {slider: Opacity}
    {single: scale text=Opacity}
    {a checkbox with Enable sound}
    {single: checkbutton text={Enable sound}}
    {radio button "Small size"}
    {single: radiobutton text={Small size}}
    {a big blue button that says Continue}
    {single: button text=Continue color=blue size=large}
    {a tiny gray label: beta}
    {single: label text=beta color=gray size=small}
    {bold label Results}
    {single: label text=Results weight=bold}
    {make a red button reading Cancel and a green button reading OK to the right}
    {row: button text=Cancel color=red | button text=OK color=green}
    {a label Email with a text field below it}
    {col: label text=Email | entry}
    {a text field with a label Password above it}
    {col: label text=Password | entry}
    {put a slider labeled Volume under a label that says Sound}
    {col: label text=Sound | scale text=Volume}
    {a purple button Next beside a gray button Back}
    {row: button text=Next color=purple | button text=Back color=gray}
    {a button called Play, and next to it a button called Stop}
    {row: button text=Play | button text=Stop}
    {I'd like a yellow label that reads Caution}
    {single: label text=Caution color=yellow}
    {show a checkbox "I agree" and a blue Submit button underneath}
    {col: checkbutton text={I agree} | button text=Submit color=blue}
    {Give me an orange slider}
    {single: scale color=orange}
    {an entry box with Search... in it}
    {single: entry text=Search...}
    {a black label with white text that says Night}
    {single: label text=Night color=black}
    {a pink radio button for Option 1 and a pink radio button for Option 2 below it}
    {col: radiobutton text={Option 1} color=pink | radiobutton text={Option 2} color=pink}
    {a large label Title on top of a small label Subtitle}
    {col: label text=Title size=large | label text=Subtitle size=small}
    {button Red}
    {single: button text=Red}
    {a button with the text Blue sky}
    {single: button text={Blue sky}}
    {a green label "Green means go"}
    {single: label text={Green means go} color=green}
    {a teal button labeled Download alongside a teal button labeled Upload}
    {row: button text=Download color=teal | button text=Upload color=teal}
    {put the word Name left of a text field}
    {row: label text=Name | entry}
    {a text field, and the word Age to its left}
    {row: label text=Age | entry}
    {create a bold red label saying Error 404}
    {single: label text={Error 404} color=red weight=bold}
    {a scale named Speed with a label Slow on its left}
    {row: label text=Slow | scale text=Speed}
    {a scale named Speed with a label Fast on its right}
    {row: scale text=Speed | label text=Fast}
    {a brown button}
    {single: button color=brown}
    {make it say Welcome back in a big label}
    {single: label text={Welcome back} size=large}
    {a checkbox labeled Wi-Fi with another checkbox labeled Bluetooth beneath it}
    {col: checkbutton text=Wi-Fi | checkbutton text=Bluetooth}
    {a white button that reads Light mode}
    {single: button text={Light mode} color=white}
    {an input field labeled Email address}
    {single: entry text={Email address}}
    {two buttons side by side: Yes and No}
    {row: button text=Yes | button text=No}
    {a label "Step 1" above a button "Start"}
    {col: label text={Step 1} | button text=Start}
    {a blue checkbox Remember password}
    {single: checkbutton text={Remember password} color=blue}
    {heavy purple label Premium}
    {single: label text=Premium color=purple weight=bold}
    {a small button Help in the corner}
    {single: button text=Help size=small}
    {a slider for Volume with the word Mute to the right of it}
    {row: scale text=Volume | label text=Mute}
    {a red label Warning over a yellow button Fix it}
    {col: label text=Warning color=red | button text={Fix it} color=yellow}
    {can i get a button that says Sign in with Google}
    {single: button text={Sign in with Google}}
    {a radio button Dark and a radio button Light next to it}
    {row: radiobutton text=Dark | radiobutton text=Light}
    {a lable with Thank you}
    {single: label text={Thank you}}
    {a buttton saying Retry}
    {single: button text=Retry}
    {a gren chekbox Accept}
    {single: checkbutton text=Accept color=green}
    {a slidr called Zoom}
    {single: scale text=Zoom}
    {a blue lable Info}
    {single: label text=Info color=blue}
    {a button "Black Friday" in red}
    {single: button text={Black Friday} color=red}
    {a label that says White noise}
    {single: label text={White noise}}
    {an orange button with the word Orange}
    {single: button text=Orange color=orange}
    {a label 'Done!' under a green button 'Finish'}
    {col: button text=Finish color=green | label text=Done!}
    {big bold button Buy}
    {single: button text=Buy size=large weight=bold}
    {small label Terms apply below a big button Order}
    {col: button text=Order size=large | label text={Terms apply} size=small}
    {a text field next to a Search button}
    {row: entry | button text=Search}
    {a Search button next to a text field}
    {row: button text=Search | entry}
    {a slider and a label Level 3 beside it}
    {row: scale | label text={Level 3}}
    {a checkbox Notifications, a label On under it}
    {col: checkbutton text=Notifications | label text=On}
    {the text Loading in gray}
    {single: label text=Loading color=gray}
    {a button saying Click here in big letters}
    {single: button text={Click here} size=large}
    {a violet radio button that says Maybe}
    {single: radiobutton text=Maybe color=purple}
    {display a grey slider labelled Contrast}
    {single: scale text=Contrast color=gray}
    {a label Score: 0}
    {single: label text={Score: 0}}
    {make a button Save and put a label Saved to the right of it}
    {row: button text=Save | label text=Saved}
    {a label Saved to the left of a button Save}
    {row: label text=Saved | button text=Save}
    {an entry for Comments with a button Post below it}
    {col: entry text=Comments | button text=Post}
    {a pink button that says Love}
    {single: button text=Love color=pink}
    {a little checkbox called Mini mode}
    {single: checkbutton text={Mini mode} size=small}
    {huge label 100%}
    {single: label text=100% size=large}
    {a green button Go above a red button Stop}
    {col: button text=Go color=green | button text=Stop color=red}
    {a red button Stop below a green button Go}
    {col: button text=Go color=green | button text=Stop color=red}
    {a button Left on the left of a button Right}
    {row: button text=Left | button text=Right}
    {a button with Next written on it in bold}
    {single: button text=Next weight=bold}
    {i want an entry, light blue}
    {single: entry color=blue}
    {make a label Version 2.1 in small text}
    {single: label text={Version 2.1} size=small}
    {a radio button named Card and one named Cash under it}
    {col: radiobutton text=Card | radiobutton text=Cash}
    {a checkbox and the words Keep me signed in to its right}
    {row: checkbutton | label text={Keep me signed in}}
    {please make a big friendly button that says Let's go}
    {single: button text={Let's go} size=large}
    {a label reading Total: $20}
    {single: label text={Total: $20}}
    {a teal entry with a teal button Send to the right}
    {row: entry color=teal | button text=Send color=teal}
    {a blue button with white text OK}
    {single: button text=OK color=blue}
    {a scale labeled Temperature and a label 20 C above it}
    {col: label text={20 C} | scale text=Temperature}
    {a heading that says Settings}
    {single: label text=Settings}
    {Button. Red. Text: Delete}
    {single: button text=Delete color=red}
    {a yellow button and a purple label}
    {col: button color=yellow | label color=purple}
    {a label hi}
    {single: label text=hi}
    {a button with "Next >" on it}
    {single: button text={Next >}}
    {an empty text field}
    {single: entry}
    {a green radio button with Yes next to a red radio button with No}
    {row: radiobutton text=Yes color=green | radiobutton text=No color=red}
    {a slider underneath a button Reset}
    {col: button text=Reset | scale}
    {the word Hello in big bold pink letters}
    {single: label text=Hello color=pink size=large weight=bold}
    {a check box for Dark mode beside a label Theme}
    {row: checkbutton text={Dark mode} | label text=Theme}
    {a label Theme beside a check box for Dark mode}
    {row: label text=Theme | checkbutton text={Dark mode}}
    {a button Undo to the left of a button Redo}
    {row: button text=Undo | button text=Redo}
    {an entry with the placeholder Type here, colored white}
    {single: entry text={Type here} color=white}
    {make a large teal label that says Ready? and a button Begin below it}
    {col: label text=Ready? color=teal size=large | button text=Begin}
    {a radio button saying Other, bold}
    {single: radiobutton text=Other weight=bold}
}
