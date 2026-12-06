# SPDX-License-Identifier: MIT
#
# The option table of text to UI, made by "text2ui.tcl options" from
# tools/text2ui/optdump.txt (the options of each widget command of ztk,
# with their defaults) and tools/text2ui/optspec.tcl (the English of each
# option). A dict: command -> option -> {type T default D values {...}
# phrases {...} post {...} adj {...} off {...} slot S chip C}. An option
# with no English has the type "". The path of complex windows reads it
# too.

namespace eval t2u {}
set t2u::options {
    button {
        activebackground {type color default #ececec values {gray blue yellow green white} phrases {{hover background color} {background on hover} {background color on hover} {active background} {hover color} {hover background} {background when active}} post {{on hover} {when hovered} {when you hover}} chip {hover background}}
        activeforeground {type color default #000000 values {white black red blue} phrases {{text color on hover} {hover foreground} {active foreground} {hover text color} {active text color}} chip {hover text color}}
        anchor {type anchor default center values {n ne e se s sw w nw center} phrases {{aligned to the} {pinned to the} {placed at the} {anchor at} anchor {anchored} {text anchored} {anchored to the}} chip anchor}
        background {type color default #d9d9d9 slot color values {red blue green yellow gray} phrases {background {background color} {bg color} {background colour}} chip color}
        bitmap {type bitmap default {} values {error info question warning hourglass questhead gray50} phrases {{stock icon} {built-in icon} {standard bitmap} bitmap {built-in bitmap} {the bitmap}} post {bitmap icon} chip bitmap}
        borderwidth {type distance default 0 values {1 2 3 4 5} phrases {{border} {border width of} {borderwidth of} {border thickness} {border width} borderwidth {border of} {a border of}} post {{pixel border} {px border} {pixel wide border}} chip {border width}}
        command {type command default {} values {onSave doQuit refresh handleClick submitForm} phrases {{when clicked runs} {on click calls} {that triggers} {triggering} {that invokes} {invoking} {bound to the command} {with the command} command {that runs} {which runs} {that calls} {which calls} {calling} {running} {on click runs}} chip command}
        compound {type enum default none values {left right top bottom center none} phrases {compound {image on the} {icon on the} {image placed}} chip {image place}}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        default {type enum default disabled values {active normal disabled} phrases {{default state} {default ring}} adj {{default} active} chip {default ring}}
        disabledforeground {type color default #a3a3a3 values {gray white black} phrases {{text color when disabled} {grayed text color} {disabled text colour} {disabled text color} {disabled foreground} {disabled color}} post {{disabled text} {text when disabled}} chip {disabled text color}}
        font {type font default TkDefaultFont values {Courier Helvetica Times Arial {Courier 14} {Helvetica 18}} phrases {in {the font} {set in} {using} {in the font} font {in font} {font family} typeface {using the font}} chip font}
        foreground {type color default #000000 values {red blue white black green yellow} phrases {{whose text is} {with text in} {text that is} {the text color} {text in the color} {font colour} {fg color} foreground {text color} {font color} {foreground color} {text colour}} chip {text color}}
        height {type int default 0 values {2 3 4 5} phrases {{height of} {rows} height {a height of}} post {{lines tall} {lines high} {rows tall}} chip height}
        highlightbackground {type color default #d9d9d9 values {gray blue white} phrases {{highlight bg} {unfocused highlight color} {highlight background} {focus ring background}} chip {highlight background}}
        highlightcolor {type color default #000000 values {blue orange red} phrases {{focus highlight color} {focus outline color} {outline color when focused} {highlight color} {focus ring color} {focus color}} chip {highlight color}}
        highlightthickness {type distance default 1 values {0 1 2 3} phrases {{focus highlight thickness} {focus outline width} {highlight width} {focus border} {highlight thickness} {focus ring width} {focus ring thickness}} chip {highlight thickness}}
        image {type image default {} values {icon logo star photo} phrases {{picture} {photo} {icon} {with the picture} {showing the image} {the icon} image {the image} {icon named} {image named}} chip image}
        justify {type justify default center values {left center right} phrases {{justify the text} {text justified} {text alignment} justify {justified} {text aligned} {aligned} {alignment}} post {justified aligned} chip justify}
        overrelief {type relief default {} values {raised sunken groove ridge solid} phrases {{relief when hovered} {hover border style} {border on hover} {hover relief} {relief on hover} overrelief} post {{when hovered} {on hover} {when you hover} {on mouse over} {when the mouse is over it}} chip {hover relief}}
        padx {type distance default 0 values {4 8 10 16 20} phrases {{horizontal pad} {padding x} {x pad} {left and right padding} {horizontal padding} padx {x padding} {side padding}} post {{pixels of horizontal padding} {px of horizontal padding} {px horizontal padding} {pixels of side padding}} chip {side padding}}
        pady {type distance default 0 values {2 4 8 10} phrases {{vertical pad} {padding y} {y pad} {top and bottom padding} {vertical padding} pady {y padding}} post {{pixels of vertical padding} {px of vertical padding} {px vertical padding}} chip {top padding}}
        relief {type relief default flat values {raised sunken groove ridge solid flat} phrases {{border relief} {relief style} {a border style of} relief {border style} {a relief of}} adj {flat flat raised raised sunken sunken grooved groove ridged ridge} post {relief border {border style}} chip relief}
        repeatdelay {type ms default 0 values {300 400 500 600} phrases {{auto-repeat delay} {repeat starts after} {delay before repeat} {repeat delay} {auto repeat delay} {repeat after}} chip {repeat delay}}
        repeatinterval {type ms default 0 values {50 100 200} phrases {{repeats every} {auto-repeat interval} {auto-repeat every} {repeat interval} {repeat every} {repeating every}} chip {repeat interval}}
        state {type enum default normal values {disabled active normal} phrases {{set to state} {its state} state {in state} {the state}} chip state}
        takefocus {type boolean default {} phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        text {type slot default {} slot text chip text}
        textvariable {type variable default {} values {status message name title} phrases {{linked to} {linked to the variable} {bound to the variable} {using the variable} {text var} {showing the variable} {text variable} textvariable {bound to} {tied to} {text from the variable}} chip {text variable}}
        underline {type int default -1 values {0 1 2} phrases {{underline character} {mnemonic} {underlined at} {underline at} underline {underlined letter} {underline index}} chip underline}
        width {type chars default 0 values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
        wraplength {type distance default 0 values {100 150 200 300} phrases {{whose text wraps at} {that wraps at} {wraps at} {wrap width} {text wraps at} {line wrap at} {wrap length} wraplength {wrap at} {wrapped at} {wrapping at}} chip {wrap length}}
    }
    label {
        activebackground {type color default #ececec values {gray blue yellow green white} phrases {{hover background color} {background on hover} {background color on hover} {active background} {hover color} {hover background} {background when active}} post {{on hover} {when hovered} {when you hover}} chip {hover background}}
        activeforeground {type color default #000000 values {white black red blue} phrases {{text color on hover} {hover foreground} {active foreground} {hover text color} {active text color}} chip {hover text color}}
        anchor {type anchor default center values {n ne e se s sw w nw center} phrases {{aligned to the} {pinned to the} {placed at the} {anchor at} anchor {anchored} {text anchored} {anchored to the}} chip anchor}
        background {type color default #d9d9d9 slot color values {red blue green yellow gray} phrases {background {background color} {bg color} {background colour}} chip color}
        bitmap {type bitmap default {} values {error info question warning hourglass questhead gray50} phrases {{stock icon} {built-in icon} {standard bitmap} bitmap {built-in bitmap} {the bitmap}} post {bitmap icon} chip bitmap}
        borderwidth {type distance default 0 values {1 2 3 4 5} phrases {{border} {border width of} {borderwidth of} {border thickness} {border width} borderwidth {border of} {a border of}} post {{pixel border} {px border} {pixel wide border}} chip {border width}}
        compound {type enum default none values {left right top bottom center none} phrases {compound {image on the} {icon on the} {image placed}} chip {image place}}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        disabledforeground {type color default #a3a3a3 values {gray white black} phrases {{text color when disabled} {grayed text color} {disabled text colour} {disabled text color} {disabled foreground} {disabled color}} post {{disabled text} {text when disabled}} chip {disabled text color}}
        font {type font default TkDefaultFont values {Courier Helvetica Times Arial {Courier 14} {Helvetica 18}} phrases {in {the font} {set in} {using} {in the font} font {in font} {font family} typeface {using the font}} chip font}
        foreground {type color default #000000 values {red blue white black green yellow} phrases {{whose text is} {with text in} {text that is} {the text color} {text in the color} {font colour} {fg color} foreground {text color} {font color} {foreground color} {text colour}} chip {text color}}
        height {type int default 0 values {2 3 4 5} phrases {{height of} {rows} height {a height of}} post {{lines tall} {lines high} {rows tall}} chip height}
        highlightbackground {type color default #d9d9d9 values {gray blue white} phrases {{highlight bg} {unfocused highlight color} {highlight background} {focus ring background}} chip {highlight background}}
        highlightcolor {type color default #000000 values {blue orange red} phrases {{focus highlight color} {focus outline color} {outline color when focused} {highlight color} {focus ring color} {focus color}} chip {highlight color}}
        highlightthickness {type distance default 0 values {0 1 2 3} phrases {{focus highlight thickness} {focus outline width} {highlight width} {focus border} {highlight thickness} {focus ring width} {focus ring thickness}} chip {highlight thickness}}
        image {type image default {} values {icon logo star photo} phrases {{picture} {photo} {icon} {with the picture} {showing the image} {the icon} image {the image} {icon named} {image named}} chip image}
        justify {type justify default center values {left center right} phrases {{justify the text} {text justified} {text alignment} justify {justified} {text aligned} {aligned} {alignment}} post {justified aligned} chip justify}
        padx {type distance default 0 values {4 8 10 16 20} phrases {{horizontal pad} {padding x} {x pad} {left and right padding} {horizontal padding} padx {x padding} {side padding}} post {{pixels of horizontal padding} {px of horizontal padding} {px horizontal padding} {pixels of side padding}} chip {side padding}}
        pady {type distance default 0 values {2 4 8 10} phrases {{vertical pad} {padding y} {y pad} {top and bottom padding} {vertical padding} pady {y padding}} post {{pixels of vertical padding} {px of vertical padding} {px vertical padding}} chip {top padding}}
        relief {type relief default flat values {raised sunken groove ridge solid flat} phrases {{border relief} {relief style} {a border style of} relief {border style} {a relief of}} adj {flat flat raised raised sunken sunken grooved groove ridged ridge} post {relief border {border style}} chip relief}
        state {type enum default normal values {disabled active normal} phrases {{set to state} {its state} state {in state} {the state}} chip state}
        takefocus {type boolean default 0 phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        text {type slot default {} slot text chip text}
        textvariable {type variable default {} values {status message name title} phrases {{linked to} {linked to the variable} {bound to the variable} {using the variable} {text var} {showing the variable} {text variable} textvariable {bound to} {tied to} {text from the variable}} chip {text variable}}
        underline {type int default -1 values {0 1 2} phrases {{underline character} {mnemonic} {underlined at} {underline at} underline {underlined letter} {underline index}} chip underline}
        width {type chars default 0 values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
        wraplength {type distance default 0 values {100 150 200 300} phrases {{whose text wraps at} {that wraps at} {wraps at} {wrap width} {text wraps at} {line wrap at} {wrap length} wraplength {wrap at} {wrapped at} {wrapping at}} chip {wrap length}}
    }
    ttk::button {
        command {type command default {} values {onSave doQuit refresh handleClick submitForm} phrases {{when clicked runs} {on click calls} {that triggers} {triggering} {that invokes} {invoking} {bound to the command} {with the command} command {that runs} {which runs} {that calls} {which calls} {calling} {running} {on click runs}} chip command}
        default {type enum default normal values {active normal disabled} phrases {{default state} {default ring}} adj {{default} active} chip {default ring}}
        takefocus {type boolean default ttk::takefocus phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        text {type slot default {} slot text chip text}
        textvariable {type variable default {} values {status message name title} phrases {{linked to} {linked to the variable} {bound to the variable} {using the variable} {text var} {showing the variable} {text variable} textvariable {bound to} {tied to} {text from the variable}} chip {text variable}}
        underline {type int default -1 values {0 1 2} phrases {{underline character} {mnemonic} {underlined at} {underline at} underline {underlined letter} {underline index}} chip underline}
        width {type chars default {} values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
        image {type image default {} values {icon logo star photo} phrases {{picture} {photo} {icon} {with the picture} {showing the image} {the icon} image {the image} {icon named} {image named}} chip image}
        compound {type enum default {} values {left right top bottom center none} phrases {compound {image on the} {icon on the} {image placed}} chip {image place}}
        padding {type distance default {} values {4 8 12 20} phrases padding chip padding}
        state {type enum default normal values {disabled active normal} phrases {{set to state} {its state} state {in state} {the state}} chip state}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        style {type name default {} values {Accent.TButton Toolbutton Big.TLabel Heading.TLabel} phrases {{using style} {with the style} {style name} style {ttk style} {the style}} chip style}
        class {type name default {} values {MyButton Tool Big Fancy} phrases {{class name} {widget class} class {of class} {the class}} chip class}
    }
    ttk::label {
        background {type color default {} slot color values {red blue green yellow gray} phrases {background {background color} {bg color} {background colour}} chip color}
        foreground {type color default {} values {red blue white black green yellow} phrases {{whose text is} {with text in} {text that is} {the text color} {text in the color} {font colour} {fg color} foreground {text color} {font color} {foreground color} {text colour}} chip {text color}}
        font {type font default {} values {Courier Helvetica Times Arial {Courier 14} {Helvetica 18}} phrases {in {the font} {set in} {using} {in the font} font {in font} {font family} typeface {using the font}} chip font}
        borderwidth {type distance default {} values {1 2 3 4 5} phrases {{border} {border width of} {borderwidth of} {border thickness} {border width} borderwidth {border of} {a border of}} post {{pixel border} {px border} {pixel wide border}} chip {border width}}
        relief {type relief default {} values {raised sunken groove ridge solid flat} phrases {{border relief} {relief style} {a border style of} relief {border style} {a relief of}} adj {flat flat raised raised sunken sunken grooved groove ridged ridge} post {relief border {border style}} chip relief}
        anchor {type anchor default w values {n ne e se s sw w nw center} phrases {{aligned to the} {pinned to the} {placed at the} {anchor at} anchor {anchored} {text anchored} {anchored to the}} chip anchor}
        justify {type justify default left values {left center right} phrases {{justify the text} {text justified} {text alignment} justify {justified} {text aligned} {aligned} {alignment}} post {justified aligned} chip justify}
        wraplength {type distance default {} values {100 150 200 300} phrases {{whose text wraps at} {that wraps at} {wraps at} {wrap width} {text wraps at} {line wrap at} {wrap length} wraplength {wrap at} {wrapped at} {wrapping at}} chip {wrap length}}
        takefocus {type boolean default {} phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        text {type slot default {} slot text chip text}
        textvariable {type variable default {} values {status message name title} phrases {{linked to} {linked to the variable} {bound to the variable} {using the variable} {text var} {showing the variable} {text variable} textvariable {bound to} {tied to} {text from the variable}} chip {text variable}}
        underline {type int default -1 values {0 1 2} phrases {{underline character} {mnemonic} {underlined at} {underline at} underline {underlined letter} {underline index}} chip underline}
        width {type chars default {} values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
        image {type image default {} values {icon logo star photo} phrases {{picture} {photo} {icon} {with the picture} {showing the image} {the icon} image {the image} {icon named} {image named}} chip image}
        compound {type enum default {} values {left right top bottom center none} phrases {compound {image on the} {icon on the} {image placed}} chip {image place}}
        padding {type distance default {} values {4 8 12 20} phrases padding chip padding}
        state {type enum default normal values {disabled active normal} phrases {{set to state} {its state} state {in state} {the state}} chip state}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        style {type name default {} values {Accent.TButton Toolbutton Big.TLabel Heading.TLabel} phrases {{using style} {with the style} {style name} style {ttk style} {the style}} chip style}
        class {type name default {} values {MyButton Tool Big Fancy} phrases {{class name} {widget class} class {of class} {the class}} chip class}
    }
    entry {
        background {type color default #ffffff slot color values {red blue green yellow gray} phrases {background {background color} {bg color} {background colour}} chip color}
        borderwidth {type distance default 1 values {1 2 3 4 5} phrases {{border} {border width of} {borderwidth of} {border thickness} {border width} borderwidth {border of} {a border of}} post {{pixel border} {px border} {pixel wide border}} chip {border width}}
        cursor {type cursor default xterm values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        disabledbackground {type {} default #d9d9d9}
        disabledforeground {type color default #a3a3a3 values {gray white black} phrases {{text color when disabled} {grayed text color} {disabled text colour} {disabled text color} {disabled foreground} {disabled color}} post {{disabled text} {text when disabled}} chip {disabled text color}}
        exportselection {type {} default 1}
        font {type font default TkTextFont values {Courier Helvetica Times Arial {Courier 14} {Helvetica 18}} phrases {in {the font} {set in} {using} {in the font} font {in font} {font family} typeface {using the font}} chip font}
        foreground {type color default #000000 values {red blue white black green yellow} phrases {{whose text is} {with text in} {text that is} {the text color} {text in the color} {font colour} {fg color} foreground {text color} {font color} {foreground color} {text colour}} chip {text color}}
        highlightbackground {type color default #d9d9d9 values {gray blue white} phrases {{highlight bg} {unfocused highlight color} {highlight background} {focus ring background}} chip {highlight background}}
        highlightcolor {type color default #000000 values {blue orange red} phrases {{focus highlight color} {focus outline color} {outline color when focused} {highlight color} {focus ring color} {focus color}} chip {highlight color}}
        highlightthickness {type distance default 1 values {0 1 2 3} phrases {{focus highlight thickness} {focus outline width} {highlight width} {focus border} {highlight thickness} {focus ring width} {focus ring thickness}} chip {highlight thickness}}
        insertbackground {type {} default #000000}
        insertborderwidth {type {} default 0}
        insertofftime {type {} default 300}
        insertontime {type {} default 600}
        insertwidth {type {} default 2}
        invalidcommand {type {} default {}}
        justify {type justify default left values {left center right} phrases {{justify the text} {text justified} {text alignment} justify {justified} {text aligned} {aligned} {alignment}} post {justified aligned} chip justify}
        readonlybackground {type {} default #d9d9d9}
        relief {type relief default sunken values {raised sunken groove ridge solid flat} phrases {{border relief} {relief style} {a border style of} relief {border style} {a relief of}} adj {flat flat raised raised sunken sunken grooved groove ridged ridge} post {relief border {border style}} chip relief}
        selectbackground {type {} default #c3c3c3}
        selectborderwidth {type {} default 0}
        selectforeground {type {} default #000000}
        show {type {} default {}}
        state {type enum default normal values {disabled active normal} phrases {{set to state} {its state} state {in state} {the state}} chip state}
        takefocus {type boolean default {} phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        textvariable {type variable default {} values {status message name title} phrases {{linked to} {linked to the variable} {bound to the variable} {using the variable} {text var} {showing the variable} {text variable} textvariable {bound to} {tied to} {text from the variable}} chip {text variable}}
        validate {type {} default none}
        validatecommand {type {} default {}}
        width {type chars default 20 values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
        xscrollcommand {type {} default {}}
        placeholder {type {} default {}}
        placeholderforeground {type {} default #b3b3b3}
    }
    ttk::entry {
        exportselection {type {} default 1}
        font {type font default TkTextFont values {Courier Helvetica Times Arial {Courier 14} {Helvetica 18}} phrases {in {the font} {set in} {using} {in the font} font {in font} {font family} typeface {using the font}} chip font}
        invalidcommand {type {} default {}}
        justify {type justify default left values {left center right} phrases {{justify the text} {text justified} {text alignment} justify {justified} {text aligned} {aligned} {alignment}} post {justified aligned} chip justify}
        show {type {} default {}}
        state {type enum default normal values {disabled active normal} phrases {{set to state} {its state} state {in state} {the state}} chip state}
        textvariable {type variable default {} values {status message name title} phrases {{linked to} {linked to the variable} {bound to the variable} {using the variable} {text var} {showing the variable} {text variable} textvariable {bound to} {tied to} {text from the variable}} chip {text variable}}
        validate {type {} default none}
        validatecommand {type {} default {}}
        width {type chars default 20 values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
        xscrollcommand {type {} default {}}
        foreground {type color default {} values {red blue white black green yellow} phrases {{whose text is} {with text in} {text that is} {the text color} {text in the color} {font colour} {fg color} foreground {text color} {font color} {foreground color} {text colour}} chip {text color}}
        background {type color default {} slot color values {red blue green yellow gray} phrases {background {background color} {bg color} {background colour}} chip color}
        takefocus {type boolean default ttk::takefocus phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        style {type name default {} values {Accent.TButton Toolbutton Big.TLabel Heading.TLabel} phrases {{using style} {with the style} {style name} style {ttk style} {the style}} chip style}
        class {type name default {} values {MyButton Tool Big Fancy} phrases {{class name} {widget class} class {of class} {the class}} chip class}
        placeholder {type {} default {}}
        placeholderforeground {type {} default #b3b3b3}
    }
    text {
        autoseparators {type {} default 1}
        background {type color default #ffffff slot color values {red blue green yellow gray} phrases {background {background color} {bg color} {background colour}} chip color}
        blockcursor {type {} default 0}
        borderwidth {type distance default 1 values {1 2 3 4 5} phrases {{border} {border width of} {borderwidth of} {border thickness} {border width} borderwidth {border of} {a border of}} post {{pixel border} {px border} {pixel wide border}} chip {border width}}
        cursor {type cursor default xterm values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        endline {type {} default {}}
        exportselection {type {} default 1}
        font {type font default TkFixedFont values {Courier Helvetica Times Arial {Courier 14} {Helvetica 18}} phrases {in {the font} {set in} {using} {in the font} font {in font} {font family} typeface {using the font}} chip font}
        foreground {type color default #000000 values {red blue white black green yellow} phrases {{whose text is} {with text in} {text that is} {the text color} {text in the color} {font colour} {fg color} foreground {text color} {font color} {foreground color} {text colour}} chip {text color}}
        height {type int default 24 values {2 3 4 5} phrases {{height of} {rows} height {a height of}} post {{lines tall} {lines high} {rows tall}} chip height}
        highlightbackground {type color default #d9d9d9 values {gray blue white} phrases {{highlight bg} {unfocused highlight color} {highlight background} {focus ring background}} chip {highlight background}}
        highlightcolor {type color default #000000 values {blue orange red} phrases {{focus highlight color} {focus outline color} {outline color when focused} {highlight color} {focus ring color} {focus color}} chip {highlight color}}
        highlightthickness {type distance default 1 values {0 1 2 3} phrases {{focus highlight thickness} {focus outline width} {highlight width} {focus border} {highlight thickness} {focus ring width} {focus ring thickness}} chip {highlight thickness}}
        inactiveselectbackground {type {} default #c3c3c3}
        insertbackground {type {} default #000000}
        insertborderwidth {type {} default 0}
        insertofftime {type {} default 300}
        insertontime {type {} default 600}
        insertunfocussed {type {} default none}
        insertwidth {type {} default 2}
        maxundo {type {} default 0}
        padx {type distance default 1 values {4 8 10 16 20} phrases {{horizontal pad} {padding x} {x pad} {left and right padding} {horizontal padding} padx {x padding} {side padding}} post {{pixels of horizontal padding} {px of horizontal padding} {px horizontal padding} {pixels of side padding}} chip {side padding}}
        pady {type distance default 1 values {2 4 8 10} phrases {{vertical pad} {padding y} {y pad} {top and bottom padding} {vertical padding} pady {y padding}} post {{pixels of vertical padding} {px of vertical padding} {px vertical padding}} chip {top padding}}
        relief {type relief default sunken values {raised sunken groove ridge solid flat} phrases {{border relief} {relief style} {a border style of} relief {border style} {a relief of}} adj {flat flat raised raised sunken sunken grooved groove ridged ridge} post {relief border {border style}} chip relief}
        selectbackground {type {} default #c3c3c3}
        selectborderwidth {type {} default 0}
        selectforeground {type {} default #000000}
        setgrid {type {} default 0}
        spacing1 {type {} default 0}
        spacing2 {type {} default 0}
        spacing3 {type {} default 0}
        startline {type {} default {}}
        state {type enum default normal values {disabled active normal} phrases {{set to state} {its state} state {in state} {the state}} chip state}
        tabs {type {} default {}}
        tabstyle {type {} default tabular}
        takefocus {type boolean default {} phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        undo {type {} default 0}
        width {type chars default 80 values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
        wrap {type {} default char}
        xscrollcommand {type {} default {}}
        yscrollcommand {type {} default {}}
    }
    spinbox {
        activebackground {type color default #ececec values {gray blue yellow green white} phrases {{hover background color} {background on hover} {background color on hover} {active background} {hover color} {hover background} {background when active}} post {{on hover} {when hovered} {when you hover}} chip {hover background}}
        background {type color default #ffffff slot color values {red blue green yellow gray} phrases {background {background color} {bg color} {background colour}} chip color}
        borderwidth {type distance default 1 values {1 2 3 4 5} phrases {{border} {border width of} {borderwidth of} {border thickness} {border width} borderwidth {border of} {a border of}} post {{pixel border} {px border} {pixel wide border}} chip {border width}}
        buttonbackground {type {} default #d9d9d9}
        buttoncursor {type {} default {}}
        buttondownrelief {type {} default raised}
        buttonuprelief {type {} default raised}
        command {type command default {} values {onSave doQuit refresh handleClick submitForm} phrases {{when clicked runs} {on click calls} {that triggers} {triggering} {that invokes} {invoking} {bound to the command} {with the command} command {that runs} {which runs} {that calls} {which calls} {calling} {running} {on click runs}} chip command}
        cursor {type cursor default xterm values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        disabledbackground {type {} default #d9d9d9}
        disabledforeground {type color default #a3a3a3 values {gray white black} phrases {{text color when disabled} {grayed text color} {disabled text colour} {disabled text color} {disabled foreground} {disabled color}} post {{disabled text} {text when disabled}} chip {disabled text color}}
        exportselection {type {} default 1}
        font {type font default TkTextFont values {Courier Helvetica Times Arial {Courier 14} {Helvetica 18}} phrases {in {the font} {set in} {using} {in the font} font {in font} {font family} typeface {using the font}} chip font}
        foreground {type color default #000000 values {red blue white black green yellow} phrases {{whose text is} {with text in} {text that is} {the text color} {text in the color} {font colour} {fg color} foreground {text color} {font color} {foreground color} {text colour}} chip {text color}}
        format {type {} default {}}
        from {type {} default 0}
        highlightbackground {type color default #d9d9d9 values {gray blue white} phrases {{highlight bg} {unfocused highlight color} {highlight background} {focus ring background}} chip {highlight background}}
        highlightcolor {type color default #000000 values {blue orange red} phrases {{focus highlight color} {focus outline color} {outline color when focused} {highlight color} {focus ring color} {focus color}} chip {highlight color}}
        highlightthickness {type distance default 1 values {0 1 2 3} phrases {{focus highlight thickness} {focus outline width} {highlight width} {focus border} {highlight thickness} {focus ring width} {focus ring thickness}} chip {highlight thickness}}
        increment {type {} default 1}
        insertbackground {type {} default #000000}
        insertborderwidth {type {} default 0}
        insertofftime {type {} default 300}
        insertontime {type {} default 600}
        insertwidth {type {} default 2}
        invalidcommand {type {} default {}}
        justify {type justify default left values {left center right} phrases {{justify the text} {text justified} {text alignment} justify {justified} {text aligned} {aligned} {alignment}} post {justified aligned} chip justify}
        relief {type relief default sunken values {raised sunken groove ridge solid flat} phrases {{border relief} {relief style} {a border style of} relief {border style} {a relief of}} adj {flat flat raised raised sunken sunken grooved groove ridged ridge} post {relief border {border style}} chip relief}
        readonlybackground {type {} default #d9d9d9}
        repeatdelay {type ms default 400 values {300 400 500 600} phrases {{auto-repeat delay} {repeat starts after} {delay before repeat} {repeat delay} {auto repeat delay} {repeat after}} chip {repeat delay}}
        repeatinterval {type ms default 100 values {50 100 200} phrases {{repeats every} {auto-repeat interval} {auto-repeat every} {repeat interval} {repeat every} {repeating every}} chip {repeat interval}}
        selectbackground {type {} default #c3c3c3}
        selectborderwidth {type {} default 0}
        selectforeground {type {} default #000000}
        state {type enum default normal values {disabled active normal} phrases {{set to state} {its state} state {in state} {the state}} chip state}
        takefocus {type boolean default {} phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        textvariable {type variable default {} values {status message name title} phrases {{linked to} {linked to the variable} {bound to the variable} {using the variable} {text var} {showing the variable} {text variable} textvariable {bound to} {tied to} {text from the variable}} chip {text variable}}
        to {type {} default 0}
        validate {type {} default none}
        validatecommand {type {} default {}}
        values {type {} default {}}
        width {type chars default 20 values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
        wrap {type {} default 0}
        xscrollcommand {type {} default {}}
        placeholder {type {} default {}}
        placeholderforeground {type {} default #b3b3b3}
    }
    ttk::spinbox {
        values {type {} default {}}
        from {type {} default 0}
        to {type {} default 0}
        increment {type {} default 1}
        format {type {} default {}}
        command {type command default {} values {onSave doQuit refresh handleClick submitForm} phrases {{when clicked runs} {on click calls} {that triggers} {triggering} {that invokes} {invoking} {bound to the command} {with the command} command {that runs} {which runs} {that calls} {which calls} {calling} {running} {on click runs}} chip command}
        wrap {type {} default 0}
        exportselection {type {} default 1}
        font {type font default TkTextFont values {Courier Helvetica Times Arial {Courier 14} {Helvetica 18}} phrases {in {the font} {set in} {using} {in the font} font {in font} {font family} typeface {using the font}} chip font}
        invalidcommand {type {} default {}}
        justify {type justify default left values {left center right} phrases {{justify the text} {text justified} {text alignment} justify {justified} {text aligned} {aligned} {alignment}} post {justified aligned} chip justify}
        show {type {} default {}}
        state {type enum default normal values {disabled active normal} phrases {{set to state} {its state} state {in state} {the state}} chip state}
        textvariable {type variable default {} values {status message name title} phrases {{linked to} {linked to the variable} {bound to the variable} {using the variable} {text var} {showing the variable} {text variable} textvariable {bound to} {tied to} {text from the variable}} chip {text variable}}
        validate {type {} default none}
        validatecommand {type {} default {}}
        width {type chars default 20 values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
        xscrollcommand {type {} default {}}
        foreground {type color default {} values {red blue white black green yellow} phrases {{whose text is} {with text in} {text that is} {the text color} {text in the color} {font colour} {fg color} foreground {text color} {font color} {foreground color} {text colour}} chip {text color}}
        background {type color default {} slot color values {red blue green yellow gray} phrases {background {background color} {bg color} {background colour}} chip color}
        takefocus {type boolean default ttk::takefocus phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        style {type name default {} values {Accent.TButton Toolbutton Big.TLabel Heading.TLabel} phrases {{using style} {with the style} {style name} style {ttk style} {the style}} chip style}
        class {type name default {} values {MyButton Tool Big Fancy} phrases {{class name} {widget class} class {of class} {the class}} chip class}
        placeholder {type {} default {}}
        placeholderforeground {type {} default #b3b3b3}
    }
    checkbutton {
        activebackground {type color default #ececec values {gray blue yellow green white} phrases {{hover background color} {background on hover} {background color on hover} {active background} {hover color} {hover background} {background when active}} post {{on hover} {when hovered} {when you hover}} chip {hover background}}
        activeforeground {type color default #000000 values {white black red blue} phrases {{text color on hover} {hover foreground} {active foreground} {hover text color} {active text color}} chip {hover text color}}
        anchor {type anchor default center values {n ne e se s sw w nw center} phrases {{aligned to the} {pinned to the} {placed at the} {anchor at} anchor {anchored} {text anchored} {anchored to the}} chip anchor}
        background {type color default #d9d9d9 slot color values {red blue green yellow gray} phrases {background {background color} {bg color} {background colour}} chip color}
        bitmap {type bitmap default {} values {error info question warning hourglass questhead gray50} phrases {{stock icon} {built-in icon} {standard bitmap} bitmap {built-in bitmap} {the bitmap}} post {bitmap icon} chip bitmap}
        borderwidth {type distance default 0 values {1 2 3 4 5} phrases {{border} {border width of} {borderwidth of} {border thickness} {border width} borderwidth {border of} {a border of}} post {{pixel border} {px border} {pixel wide border}} chip {border width}}
        command {type command default {} values {onSave doQuit refresh handleClick submitForm} phrases {{when clicked runs} {on click calls} {that triggers} {triggering} {that invokes} {invoking} {bound to the command} {with the command} command {that runs} {which runs} {that calls} {which calls} {calling} {running} {on click runs}} chip command}
        compound {type enum default none values {left right top bottom center none} phrases {compound {image on the} {icon on the} {image placed}} chip {image place}}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        disabledforeground {type color default #a3a3a3 values {gray white black} phrases {{text color when disabled} {grayed text color} {disabled text colour} {disabled text color} {disabled foreground} {disabled color}} post {{disabled text} {text when disabled}} chip {disabled text color}}
        font {type font default TkDefaultFont values {Courier Helvetica Times Arial {Courier 14} {Helvetica 18}} phrases {in {the font} {set in} {using} {in the font} font {in font} {font family} typeface {using the font}} chip font}
        foreground {type color default #000000 values {red blue white black green yellow} phrases {{whose text is} {with text in} {text that is} {the text color} {text in the color} {font colour} {fg color} foreground {text color} {font color} {foreground color} {text colour}} chip {text color}}
        height {type int default 0 values {2 3 4 5} phrases {{height of} {rows} height {a height of}} post {{lines tall} {lines high} {rows tall}} chip height}
        highlightbackground {type color default #d9d9d9 values {gray blue white} phrases {{highlight bg} {unfocused highlight color} {highlight background} {focus ring background}} chip {highlight background}}
        highlightcolor {type color default #000000 values {blue orange red} phrases {{focus highlight color} {focus outline color} {outline color when focused} {highlight color} {focus ring color} {focus color}} chip {highlight color}}
        highlightthickness {type distance default 1 values {0 1 2 3} phrases {{focus highlight thickness} {focus outline width} {highlight width} {focus border} {highlight thickness} {focus ring width} {focus ring thickness}} chip {highlight thickness}}
        image {type image default {} values {icon logo star photo} phrases {{picture} {photo} {icon} {with the picture} {showing the image} {the icon} image {the image} {icon named} {image named}} chip image}
        indicatoron {type {} default 1}
        justify {type justify default center values {left center right} phrases {{justify the text} {text justified} {text alignment} justify {justified} {text aligned} {aligned} {alignment}} post {justified aligned} chip justify}
        offrelief {type {} default raised}
        offvalue {type {} default 0}
        onvalue {type {} default 1}
        overrelief {type relief default {} values {raised sunken groove ridge solid} phrases {{relief when hovered} {hover border style} {border on hover} {hover relief} {relief on hover} overrelief} post {{when hovered} {on hover} {when you hover} {on mouse over} {when the mouse is over it}} chip {hover relief}}
        padx {type distance default 0 values {4 8 10 16 20} phrases {{horizontal pad} {padding x} {x pad} {left and right padding} {horizontal padding} padx {x padding} {side padding}} post {{pixels of horizontal padding} {px of horizontal padding} {px horizontal padding} {pixels of side padding}} chip {side padding}}
        pady {type distance default 0 values {2 4 8 10} phrases {{vertical pad} {padding y} {y pad} {top and bottom padding} {vertical padding} pady {y padding}} post {{pixels of vertical padding} {px of vertical padding} {px vertical padding}} chip {top padding}}
        relief {type relief default flat values {raised sunken groove ridge solid flat} phrases {{border relief} {relief style} {a border style of} relief {border style} {a relief of}} adj {flat flat raised raised sunken sunken grooved groove ridged ridge} post {relief border {border style}} chip relief}
        selectcolor {type {} default #ffffff}
        selectimage {type {} default {}}
        state {type enum default normal values {disabled active normal} phrases {{set to state} {its state} state {in state} {the state}} chip state}
        takefocus {type boolean default {} phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        text {type slot default {} slot text chip text}
        textvariable {type variable default {} values {status message name title} phrases {{linked to} {linked to the variable} {bound to the variable} {using the variable} {text var} {showing the variable} {text variable} textvariable {bound to} {tied to} {text from the variable}} chip {text variable}}
        tristateimage {type {} default {}}
        tristatevalue {type {} default {}}
        underline {type int default -1 values {0 1 2} phrases {{underline character} {mnemonic} {underlined at} {underline at} underline {underlined letter} {underline index}} chip underline}
        variable {type {} default {}}
        width {type chars default 0 values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
        wraplength {type distance default 0 values {100 150 200 300} phrases {{whose text wraps at} {that wraps at} {wraps at} {wrap width} {text wraps at} {line wrap at} {wrap length} wraplength {wrap at} {wrapped at} {wrapping at}} chip {wrap length}}
    }
    ttk::checkbutton {
        variable {type {} default {}}
        onvalue {type {} default 1}
        offvalue {type {} default 0}
        command {type command default {} values {onSave doQuit refresh handleClick submitForm} phrases {{when clicked runs} {on click calls} {that triggers} {triggering} {that invokes} {invoking} {bound to the command} {with the command} command {that runs} {which runs} {that calls} {which calls} {calling} {running} {on click runs}} chip command}
        takefocus {type boolean default ttk::takefocus phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        text {type slot default {} slot text chip text}
        textvariable {type variable default {} values {status message name title} phrases {{linked to} {linked to the variable} {bound to the variable} {using the variable} {text var} {showing the variable} {text variable} textvariable {bound to} {tied to} {text from the variable}} chip {text variable}}
        underline {type int default -1 values {0 1 2} phrases {{underline character} {mnemonic} {underlined at} {underline at} underline {underlined letter} {underline index}} chip underline}
        width {type chars default {} values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
        image {type image default {} values {icon logo star photo} phrases {{picture} {photo} {icon} {with the picture} {showing the image} {the icon} image {the image} {icon named} {image named}} chip image}
        compound {type enum default {} values {left right top bottom center none} phrases {compound {image on the} {icon on the} {image placed}} chip {image place}}
        padding {type distance default {} values {4 8 12 20} phrases padding chip padding}
        state {type enum default normal values {disabled active normal} phrases {{set to state} {its state} state {in state} {the state}} chip state}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        style {type name default {} values {Accent.TButton Toolbutton Big.TLabel Heading.TLabel} phrases {{using style} {with the style} {style name} style {ttk style} {the style}} chip style}
        class {type name default {} values {MyButton Tool Big Fancy} phrases {{class name} {widget class} class {of class} {the class}} chip class}
    }
    radiobutton {
        activebackground {type color default #ececec values {gray blue yellow green white} phrases {{hover background color} {background on hover} {background color on hover} {active background} {hover color} {hover background} {background when active}} post {{on hover} {when hovered} {when you hover}} chip {hover background}}
        activeforeground {type color default #000000 values {white black red blue} phrases {{text color on hover} {hover foreground} {active foreground} {hover text color} {active text color}} chip {hover text color}}
        anchor {type anchor default center values {n ne e se s sw w nw center} phrases {{aligned to the} {pinned to the} {placed at the} {anchor at} anchor {anchored} {text anchored} {anchored to the}} chip anchor}
        background {type color default #d9d9d9 slot color values {red blue green yellow gray} phrases {background {background color} {bg color} {background colour}} chip color}
        bitmap {type bitmap default {} values {error info question warning hourglass questhead gray50} phrases {{stock icon} {built-in icon} {standard bitmap} bitmap {built-in bitmap} {the bitmap}} post {bitmap icon} chip bitmap}
        borderwidth {type distance default 0 values {1 2 3 4 5} phrases {{border} {border width of} {borderwidth of} {border thickness} {border width} borderwidth {border of} {a border of}} post {{pixel border} {px border} {pixel wide border}} chip {border width}}
        command {type command default {} values {onSave doQuit refresh handleClick submitForm} phrases {{when clicked runs} {on click calls} {that triggers} {triggering} {that invokes} {invoking} {bound to the command} {with the command} command {that runs} {which runs} {that calls} {which calls} {calling} {running} {on click runs}} chip command}
        compound {type enum default none values {left right top bottom center none} phrases {compound {image on the} {icon on the} {image placed}} chip {image place}}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        disabledforeground {type color default #a3a3a3 values {gray white black} phrases {{text color when disabled} {grayed text color} {disabled text colour} {disabled text color} {disabled foreground} {disabled color}} post {{disabled text} {text when disabled}} chip {disabled text color}}
        font {type font default TkDefaultFont values {Courier Helvetica Times Arial {Courier 14} {Helvetica 18}} phrases {in {the font} {set in} {using} {in the font} font {in font} {font family} typeface {using the font}} chip font}
        foreground {type color default #000000 values {red blue white black green yellow} phrases {{whose text is} {with text in} {text that is} {the text color} {text in the color} {font colour} {fg color} foreground {text color} {font color} {foreground color} {text colour}} chip {text color}}
        height {type int default 0 values {2 3 4 5} phrases {{height of} {rows} height {a height of}} post {{lines tall} {lines high} {rows tall}} chip height}
        highlightbackground {type color default #d9d9d9 values {gray blue white} phrases {{highlight bg} {unfocused highlight color} {highlight background} {focus ring background}} chip {highlight background}}
        highlightcolor {type color default #000000 values {blue orange red} phrases {{focus highlight color} {focus outline color} {outline color when focused} {highlight color} {focus ring color} {focus color}} chip {highlight color}}
        highlightthickness {type distance default 1 values {0 1 2 3} phrases {{focus highlight thickness} {focus outline width} {highlight width} {focus border} {highlight thickness} {focus ring width} {focus ring thickness}} chip {highlight thickness}}
        image {type image default {} values {icon logo star photo} phrases {{picture} {photo} {icon} {with the picture} {showing the image} {the icon} image {the image} {icon named} {image named}} chip image}
        indicatoron {type {} default 1}
        justify {type justify default center values {left center right} phrases {{justify the text} {text justified} {text alignment} justify {justified} {text aligned} {aligned} {alignment}} post {justified aligned} chip justify}
        offrelief {type {} default raised}
        overrelief {type relief default {} values {raised sunken groove ridge solid} phrases {{relief when hovered} {hover border style} {border on hover} {hover relief} {relief on hover} overrelief} post {{when hovered} {on hover} {when you hover} {on mouse over} {when the mouse is over it}} chip {hover relief}}
        padx {type distance default 0 values {4 8 10 16 20} phrases {{horizontal pad} {padding x} {x pad} {left and right padding} {horizontal padding} padx {x padding} {side padding}} post {{pixels of horizontal padding} {px of horizontal padding} {px horizontal padding} {pixels of side padding}} chip {side padding}}
        pady {type distance default 0 values {2 4 8 10} phrases {{vertical pad} {padding y} {y pad} {top and bottom padding} {vertical padding} pady {y padding}} post {{pixels of vertical padding} {px of vertical padding} {px vertical padding}} chip {top padding}}
        relief {type relief default flat values {raised sunken groove ridge solid flat} phrases {{border relief} {relief style} {a border style of} relief {border style} {a relief of}} adj {flat flat raised raised sunken sunken grooved groove ridged ridge} post {relief border {border style}} chip relief}
        selectcolor {type {} default #ffffff}
        selectimage {type {} default {}}
        state {type enum default normal values {disabled active normal} phrases {{set to state} {its state} state {in state} {the state}} chip state}
        takefocus {type boolean default {} phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        text {type slot default {} slot text chip text}
        textvariable {type variable default {} values {status message name title} phrases {{linked to} {linked to the variable} {bound to the variable} {using the variable} {text var} {showing the variable} {text variable} textvariable {bound to} {tied to} {text from the variable}} chip {text variable}}
        tristateimage {type {} default {}}
        tristatevalue {type {} default {}}
        underline {type int default -1 values {0 1 2} phrases {{underline character} {mnemonic} {underlined at} {underline at} underline {underlined letter} {underline index}} chip underline}
        value {type {} default {}}
        variable {type {} default selectedButton}
        width {type chars default 0 values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
        wraplength {type distance default 0 values {100 150 200 300} phrases {{whose text wraps at} {that wraps at} {wraps at} {wrap width} {text wraps at} {line wrap at} {wrap length} wraplength {wrap at} {wrapped at} {wrapping at}} chip {wrap length}}
    }
    ttk::radiobutton {
        variable {type {} default ::selectedButton}
        value {type {} default 1}
        command {type command default {} values {onSave doQuit refresh handleClick submitForm} phrases {{when clicked runs} {on click calls} {that triggers} {triggering} {that invokes} {invoking} {bound to the command} {with the command} command {that runs} {which runs} {that calls} {which calls} {calling} {running} {on click runs}} chip command}
        takefocus {type boolean default ttk::takefocus phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        text {type slot default {} slot text chip text}
        textvariable {type variable default {} values {status message name title} phrases {{linked to} {linked to the variable} {bound to the variable} {using the variable} {text var} {showing the variable} {text variable} textvariable {bound to} {tied to} {text from the variable}} chip {text variable}}
        underline {type int default -1 values {0 1 2} phrases {{underline character} {mnemonic} {underlined at} {underline at} underline {underlined letter} {underline index}} chip underline}
        width {type chars default {} values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
        image {type image default {} values {icon logo star photo} phrases {{picture} {photo} {icon} {with the picture} {showing the image} {the icon} image {the image} {icon named} {image named}} chip image}
        compound {type enum default {} values {left right top bottom center none} phrases {compound {image on the} {icon on the} {image placed}} chip {image place}}
        padding {type distance default {} values {4 8 12 20} phrases padding chip padding}
        state {type enum default normal values {disabled active normal} phrases {{set to state} {its state} state {in state} {the state}} chip state}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        style {type name default {} values {Accent.TButton Toolbutton Big.TLabel Heading.TLabel} phrases {{using style} {with the style} {style name} style {ttk style} {the style}} chip style}
        class {type name default {} values {MyButton Tool Big Fancy} phrases {{class name} {widget class} class {of class} {the class}} chip class}
    }
    ttk::combobox {
        height {type int default 10 values {2 3 4 5} phrases {{height of} {rows} height {a height of}} post {{lines tall} {lines high} {rows tall}} chip height}
        postcommand {type {} default {}}
        values {type {} default {}}
        exportselection {type {} default 1}
        font {type font default TkTextFont values {Courier Helvetica Times Arial {Courier 14} {Helvetica 18}} phrases {in {the font} {set in} {using} {in the font} font {in font} {font family} typeface {using the font}} chip font}
        invalidcommand {type {} default {}}
        justify {type justify default left values {left center right} phrases {{justify the text} {text justified} {text alignment} justify {justified} {text aligned} {aligned} {alignment}} post {justified aligned} chip justify}
        show {type {} default {}}
        state {type enum default normal values {disabled active normal} phrases {{set to state} {its state} state {in state} {the state}} chip state}
        textvariable {type variable default {} values {status message name title} phrases {{linked to} {linked to the variable} {bound to the variable} {using the variable} {text var} {showing the variable} {text variable} textvariable {bound to} {tied to} {text from the variable}} chip {text variable}}
        validate {type {} default none}
        validatecommand {type {} default {}}
        width {type chars default 20 values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
        xscrollcommand {type {} default {}}
        foreground {type color default {} values {red blue white black green yellow} phrases {{whose text is} {with text in} {text that is} {the text color} {text in the color} {font colour} {fg color} foreground {text color} {font color} {foreground color} {text colour}} chip {text color}}
        background {type color default {} slot color values {red blue green yellow gray} phrases {background {background color} {bg color} {background colour}} chip color}
        takefocus {type boolean default ttk::takefocus phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        style {type name default {} values {Accent.TButton Toolbutton Big.TLabel Heading.TLabel} phrases {{using style} {with the style} {style name} style {ttk style} {the style}} chip style}
        class {type name default {} values {MyButton Tool Big Fancy} phrases {{class name} {widget class} class {of class} {the class}} chip class}
        placeholder {type {} default {}}
        placeholderforeground {type {} default #b3b3b3}
    }
    listbox {
        activestyle {type {} default dotbox}
        background {type color default #ffffff slot color values {red blue green yellow gray} phrases {background {background color} {bg color} {background colour}} chip color}
        borderwidth {type distance default 1 values {1 2 3 4 5} phrases {{border} {border width of} {borderwidth of} {border thickness} {border width} borderwidth {border of} {a border of}} post {{pixel border} {px border} {pixel wide border}} chip {border width}}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        disabledforeground {type color default #a3a3a3 values {gray white black} phrases {{text color when disabled} {grayed text color} {disabled text colour} {disabled text color} {disabled foreground} {disabled color}} post {{disabled text} {text when disabled}} chip {disabled text color}}
        exportselection {type {} default 1}
        font {type font default TkDefaultFont values {Courier Helvetica Times Arial {Courier 14} {Helvetica 18}} phrases {in {the font} {set in} {using} {in the font} font {in font} {font family} typeface {using the font}} chip font}
        foreground {type color default #000000 values {red blue white black green yellow} phrases {{whose text is} {with text in} {text that is} {the text color} {text in the color} {font colour} {fg color} foreground {text color} {font color} {foreground color} {text colour}} chip {text color}}
        height {type int default 10 values {2 3 4 5} phrases {{height of} {rows} height {a height of}} post {{lines tall} {lines high} {rows tall}} chip height}
        highlightbackground {type color default #d9d9d9 values {gray blue white} phrases {{highlight bg} {unfocused highlight color} {highlight background} {focus ring background}} chip {highlight background}}
        highlightcolor {type color default #000000 values {blue orange red} phrases {{focus highlight color} {focus outline color} {outline color when focused} {highlight color} {focus ring color} {focus color}} chip {highlight color}}
        highlightthickness {type distance default 1 values {0 1 2 3} phrases {{focus highlight thickness} {focus outline width} {highlight width} {focus border} {highlight thickness} {focus ring width} {focus ring thickness}} chip {highlight thickness}}
        justify {type justify default left values {left center right} phrases {{justify the text} {text justified} {text alignment} justify {justified} {text aligned} {aligned} {alignment}} post {justified aligned} chip justify}
        relief {type relief default sunken values {raised sunken groove ridge solid flat} phrases {{border relief} {relief style} {a border style of} relief {border style} {a relief of}} adj {flat flat raised raised sunken sunken grooved groove ridged ridge} post {relief border {border style}} chip relief}
        selectbackground {type {} default #c3c3c3}
        selectborderwidth {type {} default 0}
        selectforeground {type {} default #000000}
        selectmode {type {} default browse}
        setgrid {type {} default 0}
        state {type enum default normal values {disabled active normal} phrases {{set to state} {its state} state {in state} {the state}} chip state}
        takefocus {type boolean default {} phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        width {type chars default 20 values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
        xscrollcommand {type {} default {}}
        yscrollcommand {type {} default {}}
        listvariable {type {} default {}}
        emptytext {type {} default {}}
    }
    scale {
        activebackground {type color default #ececec values {gray blue yellow green white} phrases {{hover background color} {background on hover} {background color on hover} {active background} {hover color} {hover background} {background when active}} post {{on hover} {when hovered} {when you hover}} chip {hover background}}
        background {type color default #d9d9d9 slot color values {red blue green yellow gray} phrases {background {background color} {bg color} {background colour}} chip color}
        bigincrement {type {} default 0}
        borderwidth {type distance default 0 values {1 2 3 4 5} phrases {{border} {border width of} {borderwidth of} {border thickness} {border width} borderwidth {border of} {a border of}} post {{pixel border} {px border} {pixel wide border}} chip {border width}}
        command {type command default {} values {onSave doQuit refresh handleClick submitForm} phrases {{when clicked runs} {on click calls} {that triggers} {triggering} {that invokes} {invoking} {bound to the command} {with the command} command {that runs} {which runs} {that calls} {which calls} {calling} {running} {on click runs}} chip command}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        digits {type {} default 0}
        font {type font default TkDefaultFont values {Courier Helvetica Times Arial {Courier 14} {Helvetica 18}} phrases {in {the font} {set in} {using} {in the font} font {in font} {font family} typeface {using the font}} chip font}
        foreground {type color default #000000 values {red blue white black green yellow} phrases {{whose text is} {with text in} {text that is} {the text color} {text in the color} {font colour} {fg color} foreground {text color} {font color} {foreground color} {text colour}} chip {text color}}
        from {type {} default 0}
        highlightbackground {type color default #d9d9d9 values {gray blue white} phrases {{highlight bg} {unfocused highlight color} {highlight background} {focus ring background}} chip {highlight background}}
        highlightcolor {type color default #000000 values {blue orange red} phrases {{focus highlight color} {focus outline color} {outline color when focused} {highlight color} {focus ring color} {focus color}} chip {highlight color}}
        highlightthickness {type distance default 1 values {0 1 2 3} phrases {{focus highlight thickness} {focus outline width} {highlight width} {focus border} {highlight thickness} {focus ring width} {focus ring thickness}} chip {highlight thickness}}
        label {type {} default {}}
        length {type {} default 100}
        orient {type {} default vertical}
        relief {type relief default flat values {raised sunken groove ridge solid flat} phrases {{border relief} {relief style} {a border style of} relief {border style} {a relief of}} adj {flat flat raised raised sunken sunken grooved groove ridged ridge} post {relief border {border style}} chip relief}
        repeatdelay {type ms default 300 values {300 400 500 600} phrases {{auto-repeat delay} {repeat starts after} {delay before repeat} {repeat delay} {auto repeat delay} {repeat after}} chip {repeat delay}}
        repeatinterval {type ms default 100 values {50 100 200} phrases {{repeats every} {auto-repeat interval} {auto-repeat every} {repeat interval} {repeat every} {repeating every}} chip {repeat interval}}
        resolution {type {} default 1}
        showvalue {type {} default 1}
        sliderlength {type {} default 30}
        sliderrelief {type {} default raised}
        state {type enum default normal values {disabled active normal} phrases {{set to state} {its state} state {in state} {the state}} chip state}
        takefocus {type boolean default {} phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        tickinterval {type {} default 0}
        to {type {} default 100}
        troughcolor {type {} default #b3b3b3}
        variable {type {} default {}}
        width {type chars default 15 values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
    }
    ttk::scale {
        command {type command default {} values {onSave doQuit refresh handleClick submitForm} phrases {{when clicked runs} {on click calls} {that triggers} {triggering} {that invokes} {invoking} {bound to the command} {with the command} command {that runs} {which runs} {that calls} {which calls} {calling} {running} {on click runs}} chip command}
        variable {type {} default {}}
        orient {type {} default horizontal}
        from {type {} default 0}
        to {type {} default 1.0}
        value {type {} default 0}
        length {type {} default 100}
        state {type enum default normal values {disabled active normal} phrases {{set to state} {its state} state {in state} {the state}} chip state}
        takefocus {type boolean default ttk::takefocus phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        style {type name default {} values {Accent.TButton Toolbutton Big.TLabel Heading.TLabel} phrases {{using style} {with the style} {style name} style {ttk style} {the style}} chip style}
        class {type name default {} values {MyButton Tool Big Fancy} phrases {{class name} {widget class} class {of class} {the class}} chip class}
    }
    ttk::progressbar {
        orient {type {} default horizontal}
        length {type {} default 100}
        mode {type {} default determinate}
        maximum {type {} default 100}
        variable {type {} default {}}
        value {type {} default 0.0}
        phase {type {} default 0}
        takefocus {type boolean default {} phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        style {type name default {} values {Accent.TButton Toolbutton Big.TLabel Heading.TLabel} phrases {{using style} {with the style} {style name} style {ttk style} {the style}} chip style}
        class {type name default {} values {MyButton Tool Big Fancy} phrases {{class name} {widget class} class {of class} {the class}} chip class}
    }
    labelframe {
        borderwidth {type distance default 0 values {1 2 3 4 5} phrases {{border} {border width of} {borderwidth of} {border thickness} {border width} borderwidth {border of} {a border of}} post {{pixel border} {px border} {pixel wide border}} chip {border width}}
        class {type name default Labelframe values {MyButton Tool Big Fancy} phrases {{class name} {widget class} class {of class} {the class}} chip class}
        font {type font default TkDefaultFont values {Courier Helvetica Times Arial {Courier 14} {Helvetica 18}} phrases {in {the font} {set in} {using} {in the font} font {in font} {font family} typeface {using the font}} chip font}
        foreground {type color default #000000 values {red blue white black green yellow} phrases {{whose text is} {with text in} {text that is} {the text color} {text in the color} {font colour} {fg color} foreground {text color} {font color} {foreground color} {text colour}} chip {text color}}
        labelanchor {type {} default nw}
        labelwidget {type {} default {}}
        relief {type relief default groove values {raised sunken groove ridge solid flat} phrases {{border relief} {relief style} {a border style of} relief {border style} {a relief of}} adj {flat flat raised raised sunken sunken grooved groove ridged ridge} post {relief border {border style}} chip relief}
        text {type slot default {} slot text chip text}
        background {type color default #d9d9d9 slot color values {red blue green yellow gray} phrases {background {background color} {bg color} {background colour}} chip color}
        colormap {type {} default {}}
        container {type {} default 0}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        height {type int default 0 values {2 3 4 5} phrases {{height of} {rows} height {a height of}} post {{lines tall} {lines high} {rows tall}} chip height}
        highlightbackground {type color default #d9d9d9 values {gray blue white} phrases {{highlight bg} {unfocused highlight color} {highlight background} {focus ring background}} chip {highlight background}}
        highlightcolor {type color default #000000 values {blue orange red} phrases {{focus highlight color} {focus outline color} {outline color when focused} {highlight color} {focus ring color} {focus color}} chip {highlight color}}
        highlightthickness {type distance default 0 values {0 1 2 3} phrases {{focus highlight thickness} {focus outline width} {highlight width} {focus border} {highlight thickness} {focus ring width} {focus ring thickness}} chip {highlight thickness}}
        padx {type distance default 0 values {4 8 10 16 20} phrases {{horizontal pad} {padding x} {x pad} {left and right padding} {horizontal padding} padx {x padding} {side padding}} post {{pixels of horizontal padding} {px of horizontal padding} {px horizontal padding} {pixels of side padding}} chip {side padding}}
        pady {type distance default 0 values {2 4 8 10} phrases {{vertical pad} {padding y} {y pad} {top and bottom padding} {vertical padding} pady {y padding}} post {{pixels of vertical padding} {px of vertical padding} {px vertical padding}} chip {top padding}}
        takefocus {type boolean default 0 phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        visual {type {} default {}}
        width {type chars default 0 values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
    }
    ttk::labelframe {
        labelanchor {type {} default nw}
        text {type slot default {} slot text chip text}
        underline {type int default -1 values {0 1 2} phrases {{underline character} {mnemonic} {underlined at} {underline at} underline {underlined letter} {underline index}} chip underline}
        labelwidget {type {} default {}}
        borderwidth {type distance default {} values {1 2 3 4 5} phrases {{border} {border width of} {borderwidth of} {border thickness} {border width} borderwidth {border of} {a border of}} post {{pixel border} {px border} {pixel wide border}} chip {border width}}
        padding {type distance default {} values {4 8 12 20} phrases padding chip padding}
        relief {type relief default {} values {raised sunken groove ridge solid flat} phrases {{border relief} {relief style} {a border style of} relief {border style} {a relief of}} adj {flat flat raised raised sunken sunken grooved groove ridged ridge} post {relief border {border style}} chip relief}
        width {type chars default 0 values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
        height {type int default 0 values {2 3 4 5} phrases {{height of} {rows} height {a height of}} post {{lines tall} {lines high} {rows tall}} chip height}
        takefocus {type boolean default {} phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        style {type name default {} values {Accent.TButton Toolbutton Big.TLabel Heading.TLabel} phrases {{using style} {with the style} {style name} style {ttk style} {the style}} chip style}
        class {type name default {} values {MyButton Tool Big Fancy} phrases {{class name} {widget class} class {of class} {the class}} chip class}
    }
    frame {
        borderwidth {type distance default 0 values {1 2 3 4 5} phrases {{border} {border width of} {borderwidth of} {border thickness} {border width} borderwidth {border of} {a border of}} post {{pixel border} {px border} {pixel wide border}} chip {border width}}
        class {type name default Frame values {MyButton Tool Big Fancy} phrases {{class name} {widget class} class {of class} {the class}} chip class}
        relief {type relief default flat values {raised sunken groove ridge solid flat} phrases {{border relief} {relief style} {a border style of} relief {border style} {a relief of}} adj {flat flat raised raised sunken sunken grooved groove ridged ridge} post {relief border {border style}} chip relief}
        background {type color default #d9d9d9 slot color values {red blue green yellow gray} phrases {background {background color} {bg color} {background colour}} chip color}
        colormap {type {} default {}}
        container {type {} default 0}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        height {type int default 0 values {2 3 4 5} phrases {{height of} {rows} height {a height of}} post {{lines tall} {lines high} {rows tall}} chip height}
        highlightbackground {type color default #d9d9d9 values {gray blue white} phrases {{highlight bg} {unfocused highlight color} {highlight background} {focus ring background}} chip {highlight background}}
        highlightcolor {type color default #000000 values {blue orange red} phrases {{focus highlight color} {focus outline color} {outline color when focused} {highlight color} {focus ring color} {focus color}} chip {highlight color}}
        highlightthickness {type distance default 0 values {0 1 2 3} phrases {{focus highlight thickness} {focus outline width} {highlight width} {focus border} {highlight thickness} {focus ring width} {focus ring thickness}} chip {highlight thickness}}
        padx {type distance default 0 values {4 8 10 16 20} phrases {{horizontal pad} {padding x} {x pad} {left and right padding} {horizontal padding} padx {x padding} {side padding}} post {{pixels of horizontal padding} {px of horizontal padding} {px horizontal padding} {pixels of side padding}} chip {side padding}}
        pady {type distance default 0 values {2 4 8 10} phrases {{vertical pad} {padding y} {y pad} {top and bottom padding} {vertical padding} pady {y padding}} post {{pixels of vertical padding} {px of vertical padding} {px vertical padding}} chip {top padding}}
        takefocus {type boolean default 0 phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        visual {type {} default {}}
        width {type chars default 0 values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
    }
    ttk::frame {
        borderwidth {type distance default {} values {1 2 3 4 5} phrases {{border} {border width of} {borderwidth of} {border thickness} {border width} borderwidth {border of} {a border of}} post {{pixel border} {px border} {pixel wide border}} chip {border width}}
        padding {type distance default {} values {4 8 12 20} phrases padding chip padding}
        relief {type relief default {} values {raised sunken groove ridge solid flat} phrases {{border relief} {relief style} {a border style of} relief {border style} {a relief of}} adj {flat flat raised raised sunken sunken grooved groove ridged ridge} post {relief border {border style}} chip relief}
        width {type chars default 0 values {8 10 12 15 20 25 30 40} phrases {width {with width} {a width of}} post {{characters wide} {chars wide} wide} chip width}
        height {type int default 0 values {2 3 4 5} phrases {{height of} {rows} height {a height of}} post {{lines tall} {lines high} {rows tall}} chip height}
        takefocus {type boolean default {} phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        style {type name default {} values {Accent.TButton Toolbutton Big.TLabel Heading.TLabel} phrases {{using style} {with the style} {style name} style {ttk style} {the style}} chip style}
        class {type name default {} values {MyButton Tool Big Fancy} phrases {{class name} {widget class} class {of class} {the class}} chip class}
    }
    ttk::separator {
        orient {type {} default horizontal}
        takefocus {type boolean default {} phrases {{that takes focus} {focusable} {takes focus} {can take focus}} off {{no focus} {not focusable} {skipped by tab} {that skips focus}} chip focus}
        cursor {type cursor default {} values {hand2 watch crosshair arrow xterm fleur} phrases {{hover cursor} {cursor shape} cursor {mouse cursor} {the cursor} {pointer}} post {cursor {mouse cursor} pointer} chip cursor}
        style {type name default {} values {Accent.TButton Toolbutton Big.TLabel Heading.TLabel} phrases {{using style} {with the style} {style name} style {ttk style} {the style}} chip style}
        class {type name default {} values {MyButton Tool Big Fancy} phrases {{class name} {widget class} class {of class} {the class}} chip class}
    }
}
