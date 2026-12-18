# Markdown Widget Builder Example

An app that opens `assets/markdown/surveys.md` with `MarkdownWidgetBuilder`.
Its menu lists eight surveys, each showing part of the package:

| Survey         | Shows                                                    |
|----------------|----------------------------------------------------------|
| Choices        | Calendar, dropdown, radio buttons, checkboxes, follow-up |
|                | questions, and Save and Submit buttons                   |
| Sliders        | Default, positional, named and negative sliders, and a   |
|                | required slider                                          |
| Text           | Markdown, description boxes, headings, alignment, page   |
|                | breaks, text inputs and a `callback` button              |
| Media          | Video, audio, images and a countdown timer               |
| Layout         | Widgets side by side in rows, cell widths in percent or  |
|                | pixels, and spacers                                      |
| Logic          | Sections shown under a condition, dropdowns whose        |
|                | options follow another answer, and computed answers      |
| New Syntax     | Named and omitted parameters, labels, quotes, escapes    |
|                | and follow-up questions inside follow-up questions       |
| Retired Syntax | Forms that worked before 0.0.14, each shown as an error  |
|                | box with the form to use now                             |

The app's code is in `lib/main.dart`. It gives the widget:

- `submitUrl`, used by Submit buttons that have no URL of their own;
- `onSubmit`, which shows the answers of a `callback` button in a dialogue;
- `onMenuItemSelected`, which opens a menu item on a new page.

## Running

```bash
cd example
flutter create .
flutter run
```

To try the Submit buttons, start the test server first. It needs Python with
the `flask` and `flask_cors` packages, and listens at
`http://127.0.0.1:8081/receive-json`.

```bash
make server
```

## Choosing the Files

By default the app passes its paths in code (see below). To set them in a
file instead, create `assets/markdown/md_config.json` and list it under
`assets` in `pubspec.yaml`; the line is there, commented out. The file has
this shape:

```json
{
  "markdown": {
    "path": ""
  },
  "media": {
    "path": ""
  }
}
```

An empty path uses the bundled `assets/markdown/surveys.md` and
`assets/markdown/media/`. Files in the app's assets cannot be watched, so
restart the app after changing them.

A path may be absolute, or relative to the folder the app runs from. On
macOS that is `example/build/macos/Build/Products/Debug/`, so copy the files
there before running.

```json
{
  "markdown": {
    "path": "/Users/someone/Downloads/surveys/surveys.md"
  },
  "media": {
    "path": "/Users/someone/Downloads/surveys/media"
  }
}
```

A survey loaded from a path is watched, and the page updates when the file is
saved. If a path does not exist, the app says so and falls back to the
bundled files; if those are missing too, it shows an error.

## Passing the Paths in Code

Without `md_config.json`, the app uses the map it passes to
`loadConfigFromAssets` as `configMapFromApi`. It has the same shape, and
empty paths mean the bundled files:

```dart
final fallbackMap = {
  'markdown': {'path': ''},
  'media': {'path': ''},
};
```
