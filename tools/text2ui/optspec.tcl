# SPDX-License-Identifier: MIT
#
# The English of each option of a ztk widget, by the name of the option:
# its type, the values that the train data uses, the phrases before a
# value ("relief raised"), the words after a value ("2 pixel border"),
# the words that are the value and the option at once ("raised"), and
# the name of its chip. "text2ui.tcl options" joins this table with the
# options of each widget command (optdump.txt) and writes the option
# table lib/text2ui/options.tcl.
#
# The types: color, distance (pixels), int, ms, chars, boolean, enum,
# relief, anchor, justify, font, image, bitmap, cursor, command,
# variable, name, and slot (a slot of the widget: text, color).
#
# Each entry: name {type T values {...} phrases {...} post {...}
# adj {word value ...} chip C}. A boolean has on and off phrases: the
# phrases give 1, the off phrases give 0.

set optspec {
    text {type slot slot text chip text}
    background {type color slot color values {red blue green yellow gray}
        phrases {background {background color} {bg color} {background colour}}
        chip color}
    activebackground {type color values {gray blue yellow green white}
        phrases {{hover background color} {background on hover} {background color on hover} {active background} {hover color} {hover background} {background when active}}
        post {{on hover} {when hovered} {when you hover}}
        chip {hover background}}
    activeforeground {type color values {white black red blue}
        phrases {{text color on hover} {hover foreground} {active foreground} {hover text color} {active text color}}
        chip {hover text color}}
    anchor {type anchor values {n ne e se s sw w nw center}
        phrases {{aligned to the} {pinned to the} {placed at the} {anchor at} anchor {anchored} {text anchored} {anchored to the}}
        chip anchor}
    bitmap {type bitmap values {error info question warning hourglass questhead gray50}
        phrases {{stock icon} {built-in icon} {standard bitmap} bitmap {built-in bitmap} {the bitmap}}
        post {bitmap icon}
        chip bitmap}
    borderwidth {type distance values {1 2 3 4 5}
        phrases {{border} {border width of} {borderwidth of} {border thickness} {border width} borderwidth {border of} {a border of}}
        post {{pixel border} {px border} {pixel wide border}}
        chip {border width}}
    class {type name values {MyButton Tool Big Fancy}
        phrases {{class name} {widget class} class {of class} {the class}}
        chip class}
    command {type command values {onSave doQuit refresh handleClick submitForm}
        phrases {{when clicked runs} {on click calls} {that triggers} {triggering} {that invokes} {invoking} {bound to the command} {with the command} command {that runs} {which runs} {that calls} {which calls} {calling} {running} {on click runs}}
        chip command}
    compound {type enum values {left right top bottom center none}
        phrases {compound {image on the} {icon on the} {image placed}}
        chip {image place}}
    cursor {type cursor values {hand2 watch crosshair arrow xterm fleur}
        phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}}
        post {cursor {mouse cursor} pointer}
        chip cursor}
    default {type enum values {active normal disabled}
        phrases {{default state} {default ring}}
        adj {{default} active}
        chip {default ring}}
    disabledforeground {type color values {gray white black}
        phrases {{text color when disabled} {grayed text color} {disabled text colour} {disabled text color} {disabled foreground} {disabled color}}
        post {{disabled text} {text when disabled}}
        chip {disabled text color}}
    font {type font values {Courier Helvetica Times Arial {Courier 14} {Helvetica 18}}
        phrases {in {the font} {set in} {using} {in the font} font {in font} {font family} typeface {using the font}}
        chip font}
    foreground {type color values {red blue white black green yellow}
        phrases {{whose text is} {with text in} {text that is} {the text color} {text in the color} {font colour} {fg color} foreground {text color} {font color} {foreground color} {text colour}}
        chip {text color}}
    height {type int values {2 3 4 5}
        phrases {{height of} {rows} height {a height of}}
        post {{lines tall} {lines high} {rows tall}}
        chip height}
    highlightbackground {type color values {gray blue white}
        phrases {{highlight bg} {unfocused highlight color} {highlight background} {focus ring background}}
        chip {highlight background}}
    highlightcolor {type color values {blue orange red}
        phrases {{focus highlight color} {focus outline color} {outline color when focused} {highlight color} {focus ring color} {focus color}}
        chip {highlight color}}
    highlightthickness {type distance values {0 1 2 3}
        phrases {{focus highlight thickness} {focus outline width} {highlight width} {focus border} {highlight thickness} {focus ring width} {focus ring thickness}}
        chip {highlight thickness}}
    image {type image values {icon logo star photo}
        phrases {{picture} {photo} {icon} {with the picture} {showing the image} {the icon} image {the image} {icon named} {image named}}
        chip image}
    justify {type justify values {left center right}
        phrases {{justify the text} {text justified} {text alignment} justify {justified} {text aligned} {aligned} {alignment}}
        post {justified aligned}
        chip justify}
    overrelief {type relief values {raised sunken groove ridge solid}
        phrases {{relief when hovered} {hover border style} {border on hover} {hover relief} {relief on hover} overrelief}
        post {{when hovered} {on hover} {when you hover} {on mouse over} {when the mouse is over it}}
        chip {hover relief}}
    padding {type distance values {4 8 12 20}
        phrases {padding}
        chip padding}
    padx {type distance values {4 8 10 16 20}
        phrases {{horizontal pad} {padding x} {x pad} {left and right padding} {horizontal padding} padx {x padding} {side padding}}
        post {{pixels of horizontal padding} {px of horizontal padding} {px horizontal padding} {pixels of side padding}}
        chip {side padding}}
    pady {type distance values {2 4 8 10}
        phrases {{vertical pad} {padding y} {y pad} {top and bottom padding} {vertical padding} pady {y padding}}
        post {{pixels of vertical padding} {px of vertical padding} {px vertical padding}}
        chip {top padding}}
    relief {type relief values {raised sunken groove ridge solid flat}
        phrases {{border relief} {relief style} {a border style of} relief {border style} {a relief of}}
        adj {flat flat raised raised sunken sunken grooved groove ridged ridge}
        post {relief border {border style}}
        chip relief}
    repeatdelay {type ms values {300 400 500 600}
        phrases {{auto-repeat delay} {repeat starts after} {delay before repeat} {repeat delay} {auto repeat delay} {repeat after}}
        chip {repeat delay}}
    repeatinterval {type ms values {50 100 200}
        phrases {{repeats every} {auto-repeat interval} {auto-repeat every} {repeat interval} {repeat every} {repeating every}}
        chip {repeat interval}}
    state {type enum values {disabled active normal}
        phrases {{set to state} {its state} state {in state} {the state}}
        chip state}
    style {type name values {Accent.TButton Toolbutton Big.TLabel Heading.TLabel}
        phrases {{using style} {with the style} {style name} style {ttk style} {the style}}
        chip style}
    takefocus {type boolean
        phrases {{that takes focus} {focusable} {takes focus} {can take focus}}
        off {{no focus} {not focusable} {skipped by tab} {that skips focus}}
        chip focus}
    textvariable {type variable values {status message name title}
        phrases {{linked to} {linked to the variable} {bound to the variable} {using the variable} {text var} {showing the variable} {text variable} textvariable {bound to} {tied to} {text from the variable}}
        chip {text variable}}
    underline {type int values {0 1 2}
        phrases {{underline character} {mnemonic} {underlined at} {underline at} underline {underlined letter} {underline index}}
        chip underline}
    width {type chars values {8 10 12 15 20 25 30 40}
        phrases {width {with width} {a width of}}
        post {{characters wide} {chars wide} wide}
        chip width}
    wraplength {type distance values {100 150 200 300}
        phrases {{whose text wraps at} {that wraps at} {wraps at} {wrap width} {text wraps at} {line wrap at} {wrap length} wraplength {wrap at} {wrapped at} {wrapping at}}
        chip {wrap length}}
}
