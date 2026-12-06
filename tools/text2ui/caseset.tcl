# SPDX-License-Identifier: MIT
#
# The case set of text to UI: hand-written requests of two families
# that a review found, with the canonical string of the gold program of
# each. They went in before the fixes, and no train run reads them.
#
# - A kind word after a text names the widget of that text: "a red Stop
#   button" is a button. The words after it are the second widget.
# - A count: "two buttons" is two widgets. A request for more widgets
#   than the program has, or for a thing that is not a widget, has the
#   gold "unsupported": the parser must say so.

set caseset {
    {a big red Stop button with small text Exit}
    {col: button text=Stop color=red size=large | label text=Exit size=small}
    {a small Submit button with big text Hello}
    {col: button text=Submit size=small | label text=Hello size=large}
    {a blue Save button with the text Saved below it}
    {col: button text=Save color=blue | label text=Saved}
    {a green Go button and the word Ready under it}
    {col: button text=Go color=green | label text=Ready}
    {make a bold Login label with a Sign in button below}
    {col: label text=Login weight=bold | button text={Sign in}}
    {a tiny Mute checkbox next to a Volume slider}
    {row: checkbutton text=Mute size=small | scale text=Volume}
    {an orange Pause button with small text Paused}
    {col: button text=Pause color=orange | label text=Paused size=small}
    {a purple Help button with gray text Need help?}
    {col: button text=Help color=purple | label text={Need help?} color=gray}
    {the Name field with a Save button to its right}
    {row: entry text=Name | button text=Save}
    {a large Start button with tiny text Press to begin}
    {col: button text=Start size=large | label text={Press to begin} size=small}
    {a red Delete button}
    {single: button text=Delete color=red}
    {a Remember me checkbox}
    {single: checkbutton text={Remember me}}
    {two buttons}
    {col: button | button}
    {make two labels}
    {col: label | label}
    {two buttons side by side}
    {row: button | button}
    {a pair of checkboxes}
    {col: checkbutton | checkbutton}
    {2 sliders}
    {col: scale | scale}
    {three buttons}
    unsupported
    {make 5 labels}
    unsupported
    {a row of four checkboxes}
    unsupported
    {a login form with username and password}
    unsupported
    {a settings page}
    unsupported
    {a menu with File and Edit}
    unsupported
    {a table of users}
    unsupported
    {a dropdown with three colors}
    unsupported
}
