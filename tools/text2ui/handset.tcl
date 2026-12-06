# SPDX-License-Identifier: MIT
#
# The hand-written held-out requests of text to UI, with the canonical
# string of the gold program of each. They were written apart from the
# pieces of gen.tcl, in the words of a person. No train run reads them.

set handset {
    {make me a blue button with the word Action and the words foobar underneath}
    {col: button text=Action color=blue | label text=foobar}
    {a red button that says Delete}
    {single: button text=Delete color=red}
    {button: Save}
    {single: button text=Save}
    {i want a slider labeled Volume}
    {single: scale text=Volume}
    {a checkbox for Remember me}
    {single: checkbutton text={Remember me}}
    {green label Hello with a button OK below it}
    {col: label text=Hello color=green | button text=OK}
    {put a text field next to a button that says Go}
    {row: entry | button text=Go}
    {Big bold label saying Welcome}
    {single: label text=Welcome size=large weight=bold}
    {make a purple button "Sign up" and under it a small label "It is free"}
    {col: button text={Sign up} color=purple | label text={It is free} size=small}
    {an input box with the placeholder Search}
    {single: entry text=Search}
    {a radio button called Option A}
    {single: radiobutton text={Option A}}
    {a yellow lable that says Warning}
    {single: label text=Warning color=yellow}
    {Make a buton that says Submit, make it green}
    {single: button text=Submit color=green}
    {show the text Loading above a gray slider}
    {col: label text=Loading | scale color=gray}
    {a button with Yes and a button with No to the right of it}
    {row: button text=Yes | button text=No}
    {tiny label "v1.2" under a big orange button Start}
    {col: button text=Start color=orange size=large | label text=v1.2 size=small}
    {I need an entry field. Put a label Name to the left of it.}
    {row: label text=Name | entry}
    {pink checkbox with text Subscribe}
    {single: checkbutton text=Subscribe color=pink}
    {a black button reading Quit}
    {single: button text=Quit color=black}
    {can you give me a white label with the words Hello there}
    {single: label text={Hello there} color=white}
    {a teal slider named Speed with the label Fast above it}
    {col: label text=Fast | scale text=Speed color=teal}
    {give me a button labelled Continue and the text Step 2 of 3 below}
    {col: button text=Continue | label text={Step 2 of 3}}
    {a checkbox Accept terms to the left of a blue button Next}
    {row: checkbutton text={Accept terms} | button text=Next color=blue}
    {label: Score}
    {single: label text=Score}
    {big red Stop button}
    {single: button text=Stop color=red size=large}
    {Just a bold button saying Click}
    {single: button text=Click weight=bold}
    {a brown radio button that says Coffee and a radio button Tea below it}
    {col: radiobutton text=Coffee color=brown | radiobutton text=Tea}
    {a slider for Brightness}
    {single: scale text=Brightness}
    {an orange label with the text Hot and a blue label Cold beside it}
    {row: label text=Hot color=orange | label text=Cold color=blue}
    {Create a textbox, and above it the words Your email}
    {col: label text={Your email} | entry}
    {a gren button that says Go}
    {single: button text=Go color=green}
    {make a small grey label Version 3}
    {single: label text={Version 3} color=gray size=small}
    {two things: a button Play and a button Pause on its right}
    {row: button text=Play | button text=Pause}
    {a label that reads "Are you sure?" and a red button Yes below}
    {col: label text={Are you sure?} | button text=Yes color=red}
    {a violet checkbox labeled Dark theme}
    {single: checkbutton text={Dark theme} color=purple}
    {i'd like a big button with the text Order now}
    {single: button text={Order now} size=large}
    {please put the word Total above an entry}
    {col: label text=Total | entry}
    {a label Status with a green button Refresh on the right}
    {row: label text=Status | button text=Refresh color=green}
    {make a pushbutton, text Apply, color blue}
    {single: button text=Apply color=blue}
    {a scale with the caption Zoom level}
    {single: scale text={Zoom level}}
    {heading text Settings in bold}
    {single: label text=Settings weight=bold}
    {make me a bluе button that says Action}
    {single: button text=Action color=blue}
    {create a slider and put Min to its left}
    {row: label text=Min | scale}
    {a big pink button that says Love it with a little caption Thanks underneath}
    {col: button text={Love it} color=pink size=large | label text=Thanks size=small}
    {a checkbox Wifi and a checkbox Bluetooth under it}
    {col: checkbutton text=Wifi | checkbutton text=Bluetooth}
    {an entry with Hello typed in it}
    {single: entry text=Hello}
    {red label ERROR}
    {single: label text=ERROR color=red}
    {I want a button that says Ok in yellow, and the text Press it on top}
    {col: label text={Press it} | button text=Ok color=yellow}
    {radio Male and radio Female to the right}
    {row: radiobutton text=Male | radiobutton text=Female}
    {a blue slider with a label Level 5 left of it}
    {row: label text={Level 5} | scale color=blue}
    {make a heavy black label that says Title}
    {single: label text=Title color=black weight=bold}
    {a green entry}
    {single: entry color=green}
}
