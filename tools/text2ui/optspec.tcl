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
# variable, name, string (one word, or words in quotes), and slot (a
# slot of the widget: text, color).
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
        phrases {{disabled text} {text color when disabled} {grayed text color} {disabled text colour} {disabled text color} {disabled foreground} {disabled color}}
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
    state {type enum values {disabled active normal readonly}
        phrases {{set to state} {its state} state {in state} {the state}}
        adj {{read only} readonly {read-only} readonly readonly readonly}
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
    autoseparators {type boolean
        phrases {{auto separators} {with undo separators} {automatic undo separators}}
        off {{no auto separators} {no undo separators}}
        chip {undo separators}}
    blockcursor {type boolean
        phrases {{block cursor} {a block cursor} {block caret}}
        off {{thin cursor} {line cursor}}
        chip {block cursor}}
    buttonbackground {type color values {gray blue white}
        phrases {{button background} {arrow background} {spin button color} {arrow color}}
        chip {arrow color}}
    buttoncursor {type cursor values {hand2 arrow watch}
        phrases {{button cursor} {arrow cursor} {cursor over the arrows}}
        chip {arrow cursor}}
    buttondownrelief {type relief values {sunken groove flat}
        phrases {{pressed arrow relief} {button down relief} {relief of a pressed arrow}}
        chip {pressed arrow relief}}
    buttonuprelief {type relief values {raised flat ridge}
        phrases {{arrow relief} {button up relief} {relief of the arrows}}
        chip {arrow relief}}
    disabledbackground {type color values {gray white yellow}
        phrases {{disabled background} {background when disabled} {disabled background color}}
        chip {disabled background}}
    endline {type int values {10 20 50}
        phrases {{end line} {last line} {ending at line} {ends at line}}
        chip {end line}}
    exportselection {type boolean
        phrases {{exports the selection} {that exports the selection} {export selection}}
        off {{no export selection} {not exporting the selection} {does not export the selection}}
        chip {export selection}}
    format {type format values {%.2f %5.1f %3.0f}
        phrases {format {number format} {formatted as} {with the format}}
        chip format}
    from {type int values {0 1 5 10}
        phrases {minimum {min value} {lowest value} {smallest value}}
        chip from}
    to {type int values {10 20 50 100}
        phrases {maximum {max value} {highest value} {largest value}}
        chip to}
    inactiveselectbackground {type color values {gray yellow blue}
        phrases {{inactive selection color} {unfocused selection color} {selection color when unfocused}}
        chip {inactive selection}}
    increment {type int values {1 2 5 10}
        phrases {increment {step size} {increments of} {stepping by} {step}}
        chip step}
    insertbackground {type color values {red blue black}
        phrases {{caret color} {insert color} {insertion cursor color} {text cursor color}}
        chip {caret color}}
    insertborderwidth {type distance values {1 2}
        phrases {{caret border} {insert border width} {caret border width}}
        chip {caret border}}
    insertofftime {type ms values {200 300 500}
        phrases {{caret off time} {blink off time} {cursor off time}}
        chip {blink off}}
    insertontime {type ms values {400 600 800}
        phrases {{caret on time} {blink on time} {cursor on time}}
        chip {blink on}}
    insertunfocussed {type enum values {hollow solid none}
        phrases {{caret when unfocused} {unfocused caret} {caret without focus}}
        chip {unfocused caret}}
    insertwidth {type distance values {1 2 3 4}
        phrases {{caret width} {insert width} {text cursor width}}
        chip {caret width}}
    invalidcommand {type command values {onBad warnUser beep}
        phrases {{invalid command} {on invalid runs} {when invalid calls} {that calls on bad input}}
        chip {invalid command}}
    maxundo {type int values {10 50 100}
        phrases {{max undo} {undo limit} {undo levels} {at most undo steps}}
        chip {undo limit}}
    placeholder {type slot slot text chip text}
    placeholderforeground {type color values {gray blue}
        phrases {{placeholder color} {hint color} {placeholder text color}}
        chip {placeholder color}
        post {{placeholder color} {placeholder text color} {placeholder text}}}
    readonlybackground {type color values {gray yellow white}
        phrases {{read only background} {readonly background} {background when read only}}
        chip {read-only background}}
    selectbackground {type color values {blue yellow green}
        phrases {{selection color} {selection background} {select background}}
        chip {selection color}}
    selectborderwidth {type distance values {0 1 2}
        phrases {{selection border} {selection border width} {select border width}}
        chip {selection border}}
    selectforeground {type color values {white black}
        phrases {{selected text color} {selection text color} {select foreground}}
        chip {selected text color}}
    setgrid {type boolean
        phrases {{sets the grid} {set grid} {that sets the window grid}}
        off {{no set grid} {not setting the grid}}
        chip {set grid}}
    show {type char values {* •}
        phrases {show {masked with} {hidden with} {shows the character}}
        chip {mask character}}
    spacing1 {type distance values {2 4 8}
        phrases {{space above lines} {paragraph spacing above} {spacing above}}
        chip {space above}}
    spacing2 {type distance values {1 2 4}
        phrases {{line spacing} {space between wrapped lines} {wrapped line spacing}}
        chip {line spacing}}
    spacing3 {type distance values {2 4 8}
        phrases {{space below lines} {paragraph spacing below} {spacing below}}
        chip {space below}}
    startline {type int values {1 5 10}
        phrases {{start line} {first line} {starting at line} {starts at line}}
        chip {start line}}
    tabs {type distance values {40 60 80}
        phrases {{tab stops at} {tabs at} {tab stop} {tab width}}
        chip tabs}
    tabstyle {type enum values {tabular wordprocessor}
        phrases {{tab style} {tabs in the style}}
        chip {tab style}}
    undo {type boolean
        phrases {{with undo} {undo enabled} {that can undo} {undoable}}
        off {{no undo} {without undo} {undo off}}
        chip undo}
    validate {type enum values {key focus focusout all}
        phrases {{validate on} {validation on} {validates on} {checked on}}
        chip validate}
    validatecommand {type command values {checkInput isNumber validate}
        phrases {{validate command} {validated by} {checked by} {validation command}}
        chip {validate command}}
    values {type list values {{Small Medium Large} {Red Green Blue} {Low High}}
        phrases {values options choices}
        chip options}
    wrap {type enum values {word char none}
        phrases {wrap {wrapping} {wraps by} {wrap mode}}
        adj {{word wrapped} word {word wrap} word {no wrap} none {no wrapping} none {char wrapped} char}
        chip wrap}
    xscrollcommand {type command values {hscroll onScrollX}
        phrases {{horizontal scroll command} {x scroll command} {scrolls sideways with}}
        chip {x scroll}}
    yscrollcommand {type command values {vscroll onScrollY}
        phrases {{vertical scroll command} {y scroll command} {scrolls with}}
        chip {y scroll}}
    indicatoron {type boolean
        phrases {{with an indicator} {indicator shown} {showing the indicator} {indicator on} {with its indicator}}
        off {{no indicator} {without an indicator} {indicator off} {indicator hidden} {hiding the indicator}}
        chip indicator}
    offrelief {type relief values {flat raised sunken groove ridge}
        phrases {{off relief} {relief when off} {relief when unchecked} {unchecked relief} {relief when not selected}}
        chip {off relief}}
    offvalue {type name values {declined unset nope cleared}
        phrases {{off value} {value when off} {value when unchecked} {unchecked value} offvalue}
        chip {off value}}
    onvalue {type name values {accepted agreed chosen picked}
        phrases {{on value} {value when on} {value when checked} {checked value} onvalue}
        chip {on value}}
    selectcolor {type color values {green blue red yellow}
        phrases {{check color} {indicator color} {select color} {color of the check} {box color when checked}}
        chip {check color}}
    selectimage {type image values {checked tick on_icon}
        phrases {{selected image} {image when selected} {checked image} {select image} {image when checked}}
        chip {selected image}}
    tristateimage {type image values {mixed partial dash}
        phrases {{tristate image} {mixed state image} {image when mixed} {third state image}}
        chip {tristate image}}
    tristatevalue {type name values {mixed partial unknown}
        phrases {{tristate value} {mixed value} {value when mixed} {third state value}}
        chip {tristate value}}
    variable {type variable values {agree choice size mode}
        phrases {{state variable} {stored in the variable} {state stored in} {selection variable} {value variable}}
        chip variable}
    radiobutton/value {type name values {small medium large first second}
        phrases {{radio value} {its value} {that selects the value} {selecting the value} {with the value}}
        chip value}
    postcommand {type command values {loadItems fillList refreshChoices}
        phrases {{post command} {on open runs} {on open calls} {filled on open by} {that fills itself with}}
        chip {post command}}
    activestyle {type enum values {dotbox underline none}
        phrases {{active style} {active item style} {active row style} {current item shown with}}
        adj {{underlined active item} underline {dotted box} dotbox}
        chip {active style}}
    emptytext {type string values {{No items} {Nothing here} Empty {No results}}
        phrases {{empty text} {text when empty} {shows when empty} {empty message} {placeholder when empty}}
        chip {empty text}}
    listvariable {type variable values {items fruits names}
        phrases {{list variable} {items from the variable} {items in the variable} listvariable {list from}}
        chip {list variable}}
    selectmode {type enum values {single browse multiple extended}
        phrases {{select mode} {selection mode} selectmode {that selects in mode}}
        adj {{multi select} multiple {multiple selection} multiple {single selection} single {multi-select} multiple {extended selection} extended}
        chip {select mode}}
    bigincrement {type int values {10 20 25}
        phrases {{big step} {big increment} {page step} {large step}}
        chip {big step}}
    digits {type int values {2 3 4}
        phrases {{digits of} {precision of} {digit count} {number of digits}}
        post {digits {significant digits} {digit precision}}
        chip digits}
    label {type slot slot text chip text}
    length {type distance values {150 200 300 400}
        phrases {length {length of} {a length of} {long by}}
        post {{pixels long} {px long} {pixel long}}
        chip length}
    orient {type enum values {horizontal vertical}
        phrases {orientation {oriented} orient {orientation of}}
        adj {vertical vertical horizontal horizontal upright vertical}
        chip orientation}
    resolution {type int values {1 2 5 10}
        phrases {resolution {step size} {snaps to} {snapping to}}
        chip step}
    showvalue {type boolean
        phrases {{showing its value} {shows the value} {with the value shown} {value shown} {that shows its value}}
        off {{no value shown} {hiding the value} {value hidden} {without the value shown} {that hides its value}}
        chip {show value}}
    sliderlength {type distance values {20 30 40}
        phrases {{slider length} {handle length} {thumb length} {knob length}}
        chip {handle length}}
    sliderrelief {type relief values {raised sunken flat groove}
        phrases {{slider relief} {handle relief} {knob relief} {thumb relief}}
        chip {handle relief}}
    tickinterval {type int values {10 20 25 50}
        phrases {{ticks every} {tick interval} {tick marks every} {a tick every} {tick interval of}}
        chip ticks}
    troughcolor {type color values {gray blue yellow}
        phrases {{trough color} {track color} {groove color} {trough colour} {track colour}}
        chip {track color}}
    value {type int values {10 25 30 50 75}
        phrases {value {current value} {starting value} {initial value}}
        chip value}
    maximum {type int values {50 100 200 500}
        phrases {maximum {maximum of} {max value} {out of a maximum of}}
        chip maximum}
    mode {type enum values {determinate indeterminate}
        phrases {mode {in mode} {in the mode} {progress mode}}
        adj {indeterminate indeterminate determinate determinate}
        chip mode}
    phase {type int values {0 1 2 3}
        phrases {phase {animation phase} {phase of} {at phase}}
        chip phase}
    colormap {type enum values {new}
        phrases {colormap {color map} {with the colormap}}
        adj {{own colormap} new {private colormap} new {new colormap} new}
        chip colormap}
    container {type boolean
        phrases {{as a container} {that is a container} {container for an app} {that embeds an app} {embedding an app}}
        off {{not a container} {no container}}
        chip container}
    visual {type enum values {best default truecolor}
        phrases {visual {visual of} {visual type} {with the visual}}
        chip visual}
    labelanchor {type anchor values {n ne nw s sw se e w}
        phrases {{title at the} {title anchored} {title anchor} {title anchored to the} {with the title at the} {caption at the}}
        chip {label place}}
    labelwidget {type name values {title heading caption}
        phrases {{title widget} {labelled by the widget} {with the title widget} {heading widget} {captioned by the widget}}
        chip {label widget}}
    spinbox/wrap {type boolean
        phrases {{wraps around} {that wraps around} {wrapping around} {wraps at the ends} {cycles around}}
        off {{no wrap around} {stops at the ends} {does not wrap around}}
        chip {wrap around}}
}
