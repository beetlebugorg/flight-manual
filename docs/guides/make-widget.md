# Make a widget

This page turns a request in English into the code of a ztk widget, and draws the widget. Type a request in the field, such as "a red button that says Stop" or "a slider called Volume with a label Loud above it". Press Enter, or click the widget, to light it. After the first light, each new widget of the page is lit. A widget with no text gets the name of its kind, such as "Button".

```make-widget
make me a blue button with the word Action and the words foobar underneath
```

The search field at the top does the same: type a request there, and the first result is "Make: ..." with the code and the widget.

## What it can make

- One or two widgets: a button, a label, a text field, a checkbox, a radio button, or a slider.
- A text, a color, a size (small, normal, or large), and bold for each widget.
- The place of the second widget: above, below, left, or right of the first.
- "two buttons" makes two widgets of the kind.

For other requests, such as three widgets or a form, it says that the request is not supported yet. It does not make a wrong widget.

## How it works

A small model in the browser tags each word of the request, and a search finds the best program that the tags allow. The percent above the code is the measured accuracy of the answers with that score. The plugin `fm:web/text2ui/plugin.tcl` puts this on a site ([Plugins](../reference/plugins.md)). [Text to UI](https://github.com/beetlebugorg/flight-manual/blob/main/docs/dev/text-to-ui.md) has the design and the results.

## Put it on your site

1. Turn on the panel and the plugin in the site file:

   ```tcl
   panel   1
   plugins {fm:web/text2ui/plugin.tcl}
   allow   {file}
   ```

2. Put the model `text2ui-model.b64` next to the site file. With no model, the plugin uses its rules.
3. Put a WebAssembly build of ztk at `play/` of the site, or put the URL of one in the file `text2ui-ztk.txt` next to the site file.
4. Put the fence `make-widget` on a page. Its text is the first request.
