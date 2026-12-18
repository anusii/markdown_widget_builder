<!-- markdownlint-disable MD041 -->

[![Flutter](https://img.shields.io/badge/Made%20with-Flutter-blue.svg)](https://flutter.dev/)
[![Pub Package](https://img.shields.io/pub/v/markdown_widget_builder)](https://pub.dev/packages/markdown_widget_builder)
[![GitHub Issues](https://img.shields.io/github/issues/anusii/markdown_widget_builder)](https://github.com/anusii/markdown_widget_builder/issues)
[![GitHub License](https://img.shields.io/github/license/anusii/markdown_widget_builder)](https://raw.githubusercontent.com/anusii/markdown_widget_builder/main/LICENSE)

# Markdown Widget Builder

Write a survey in markdown and show it in Flutter as a working form. Ordinary
markdown is shown as text; lines starting with `%%` become widgets.

```markdown
How would you rate your mood today?

%% Slider(mood, 0, 10, 5)
```

## Contents

- [Quick Start](#quick-start)
- [Writing Commands](#writing-commands)
- [Command Index](#command-index)
- [Inputs](#inputs)
- [Linking Widgets](#linking-widgets)
- [Lists and Tables](#lists-and-tables)
- [Records](#records)
- [Buttons](#buttons)
- [Layout](#layout)
- [Media](#media)
- [Output](#output)
- [Using the Widget](#using-the-widget)
- [Upgrading from 0.0.13](#upgrading-from-0013)
- [Extending the Package](#extending-the-package)

## Quick Start

Requires Flutter 3.47 or later.

```bash
flutter pub add markdown_widget_builder
```

On Linux, video and audio also need system libraries: libmpv for video
(used by `media_kit`) and GStreamer for audio (used by `audioplayers`). On
Debian or Ubuntu:

```bash
sudo apt install libmpv-dev mpv libgstreamer1.0-dev \
  libgstreamer-plugins-base1.0-dev gstreamer1.0-plugins-good
```

Without them the Linux build fails or media does not play.
`gstreamer1.0-plugins-good` lets GStreamer decode MP3 and other common
formats. For other distributions, see the Linux notes of `media_kit` and
`audioplayers`.

[`Location`](#location) finds where the device is with `geolocator`, which
needs the app to ask for the location:

- **Android**: the `ACCESS_FINE_LOCATION` and `ACCESS_COARSE_LOCATION`
  permissions in `AndroidManifest.xml`.
- **iOS**: `NSLocationWhenInUseUsageDescription` in `ios/Runner/Info.plist`.
- **macOS**: `NSLocationUsageDescription` in `Info.plist`, and the
  entitlement `com.apple.security.personal-information.location`.

Other platforms need nothing extra. Where the location cannot be found, it
may still be typed in.

Save a survey as `assets/survey.md` and list it under `flutter: assets:` in
your app's `pubspec.yaml`:

```markdown
What is your name?

%% InputSL(full_name)

%% Button(Done, callback)
```

Show it:

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'package:markdown_widget_builder/markdown_widget_builder.dart';

void main() => runApp(const MaterialApp(home: SurveyPage()));

class SurveyPage extends StatelessWidget {
  const SurveyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Survey')),
      body: FutureBuilder<String>(
        future: rootBundle.loadString('assets/survey.md'),
        builder: (context, snapshot) => snapshot.hasData
            ? SingleChildScrollView(
                child: MarkdownWidgetBuilder(
                  content: snapshot.data!,
                  title: 'Survey',
                  onSubmit: (responses) => debugPrint('$responses'),
                ),
              )
            : const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
```

Keep the builder inside a `Scaffold` (it shows messages in snack bars) and a
scroll view (surveys are usually taller than the screen).

## Writing Commands

### Command Format

A command is `%%` followed by the command name and, usually, arguments in
brackets:

```text
%% Name(argument, argument, ...)
```

Spaces after `%%` are optional. A block command wraps content between a
`-Begin` and an `-End` line:

```text
%% Name-Begin(arguments)
content
%% Name-End
```

A command is a block only when it wraps several lines of content
([`Description`](#description), [`Show`](#show), [`Hidden`](#hidden),
[`Row`](#row), [`Cell`](#cell)) or a list ([`Dropdown`](#dropdown),
[`Menu`](#menu), [`Button`](#button)). Everything else, including headings
and aligned text, is a one-line command.

Command names are case-sensitive: `InputSL` works, `inputSL` does not.

### Names and Ids

Every input has a **name**, and every hidden section an **id**. They identify
the input or section: a name is the key of the answer in the output, and
names and ids are how other commands refer to them.

Names and ids may contain only letters, digits, `_`, `-` and `.`, with no
spaces. They never need quotes, and are case-sensitive.

| Valid                                    | Not valid                   |
|------------------------------------------|-----------------------------|
| `mood`, `last_visit`, `Q2.1`, `pain-now` | `last visit`, `a,b`, `Q(1)` |

Text that people read, such as a field's label, goes in a separate `label`
parameter and may contain anything:

```markdown
%% InputSL(full_name, label=Your full name)
```

Letters from any script are allowed, so `心情` is a valid name.

### Parameters

Parameters may be given by position, by name (`key=value`), or both.
Positional values come first; named values may follow in any order.

```markdown
%% Slider(mood, 0, 10, 5)
%% Slider(name=mood, max=10, value=5)
%% Slider(mood, max=10)
```

Optional parameters may be left out and take their default. To skip one by
position, leave it empty: `%% Image("photo.jpg",,300)` sets only the height.

### Text Values

Labels, values and other text may contain spaces and balanced brackets as
they are. Spaces around a value are removed. A value may run over several
lines; the line breaks become spaces, and a blank line ends the command.

Put a value in quotes (`"..."` or `'...'`) when it contains a comma or an
unbalanced bracket. A quote counts only as the first character of a value,
so `Don't know` needs none. File names are the exception: they always go in
quotes (see [Media](#media)).

Either kind of quote may be used for any value, and the two may be mixed in
one command, but each value must open and close with the same kind. Inside
one kind, the other needs no escape:

```markdown
%% Radio(smoker, 'daily', "Yes, every day")
%% Radio(smoker, sometimes, "It's, um, complicated")
%% Radio(smoker, no, 'No, never "really" smoked')
```

`"No, never'` is an error (*Missing closing "*), as the value opens with
`"` but is never closed by one.

| Escape | Gives      | Escape | Gives |
|--------|------------|--------|-------|
| `\,`   | `,`        | `\'`   | `'`   |
| `\(`   | `(`        | `\=`   | `=`   |
| `\)`   | `)`        | `\%`   | `%`   |
| `\"`   | `"`        | `\\`   | `\`   |
| `\n`   | Line break |        |       |

Any other backslash is kept. Use `\=` when an unquoted value starts with a
word followed by `=`. Write `\%%` in ordinary text to show `%%`.

### Errors

A command that cannot be rendered is shown in a red box, with its source and
the reason, where it was written:

| Written                      | Reported (shortened)                     |
|------------------------------|------------------------------------------|
| `%% inputSL(full_name)`      | Unknown command; did you mean "InputSL"? |
| `%% InputSL(last visit)`     | Invalid "name"; try "last_visit".        |
| `%% Slider(mood, scale=1)`   | Unknown parameter "scale".               |
| `%% Slider(mood, 0, 10, 50)` | "value" must be between "min" and "max". |
| `%% Hidden-Begin(a)` alone   | No matching "%% Hidden-End".             |
| `%% H2-Begin Hi %% H2-End`   | "%% H2" is a one-line command.           |
| `%% Image(clinic.jpg)`       | Put "file" in quotes: "clinic.jpg".      |
| `%% Show-Begin(pet = yes)`   | To compare, write "==": pet == yes.      |
| `%% Show-Begin(pets == yes)` | No input is named "pets".                |

## Command Index

| Command                       | Purpose                               |
|-------------------------------|---------------------------------------|
| [`InputSL`](#inputsl)         | One-line text box                     |
| [`InputML`](#inputml)         | Multi-line text box                   |
| [`Calendar`](#calendar)       | Date picker                           |
| [`Time`](#time)               | Time of day, with a "now" button      |
| [`Number`](#number)           | Number, checked as it is typed        |
| [`Location`](#location)       | Latitude and longitude                |
| [`Dropdown`](#dropdown)       | Dropdown list, searched if long       |
| [`Slider`](#slider)           | Slider                                |
| [`Radio`](#radio)             | Radio button (one choice)             |
| [`Checkbox`](#checkbox)       | Checkbox (several choices)            |
| [`Show`](#show)               | Section shown while a condition holds |
| [`Hidden`](#hidden)           | Section opened by linked options      |
| [`Set`](#set)                 | Fill in an input from other answers   |
| [`Variable`](#variable)       | An answer worked out, not asked       |
| [`Confirm`](#confirm)         | Ask before an answer changes          |
| [`List`](#list)               | Items for a table, by another answer  |
| [`Counts`](#counts)           | A table of counts                     |
| [`Repeat`](#repeat)           | Records of the same questions         |
| [`RepeatTable`](#repeattable) | A table of the records of a repeat    |
| [`Button`](#button)           | Save, send, hand over or give answers |
| [`Review`](#review)           | Answers to check before a button acts |
| [`Popup`](#popup)             | Markdown in a dialogue, e.g. help     |
| [`Description`](#description) | Markdown in a grey box                |
| [`Note`](#note)               | Markdown that shows answers           |
| [`Group`](#group)             | Questions in a titled, coloured box   |
| [`H1` to `H6`](#headings)     | Headings                              |
| [`Align`](#align)             | Aligned text                          |
| [`Row`](#row)                 | Widgets side by side                  |
| [`Cell`](#cell)               | One part of a row, with its width     |
| [`Spacer`](#spacer)           | Blank space, in a row or between rows |
| [`EmptyLine`](#emptyline)     | Vertical space                        |
| [`PageBreak`](#pagebreak)     | New page, shown when needed           |
| [`Menu`](#menu)               | Menu of several surveys               |
| [`Slot`](#slot)               | A widget of the app's own             |
| [`Image`](#image)             | Image                                 |
| [`Video`](#video)             | Video player                          |
| [`Audio`](#audio)             | Audio player                          |
| [`Timer`](#timer)             | Countdown timer                       |

## Inputs

### InputSL

A one-line text box.

```text
%% InputSL(name, [label])
```

| Parameter | Default | Meaning                            |
|-----------|---------|------------------------------------|
| `name`    | —       | Name of the input                  |
| `label`   | None    | Text shown inside the box's border |

```markdown
What is your name?

%% InputSL(full_name, label=Full name)
```

Output: `"full_name": "Alex Lee"`. Left out if empty.

### InputML

A text box that grows to several lines. Parameters as [`InputSL`](#inputsl).

```markdown
Anything else you would like to tell us?

%% InputML(comments)
```

Output: `"comments": "Text with\nline breaks"`.

### Calendar

A date picker.

```text
%% Calendar(name, [label])
```

| Parameter | Default | Meaning                                |
|-----------|---------|----------------------------------------|
| `name`    | —       | Name of the input                      |
| `label`   | None    | Text shown inside the field's border   |
| `value`   | None    | Starting date: YYYY-MM-DD or `{today}` |

```markdown
When did you last see a doctor?

%% Calendar(last_visit)
```

Output: `"last_visit": "2026-11-30"` (YYYY-MM-DD).

### Time

A time of day on the 24 hour clock. Typed as four digits, which become
HH:MM, or set to the present with the clock button.

```text
%% Time(name, [label], [date], [value])
```

| Parameter | Default | Meaning                                         |
|-----------|---------|-------------------------------------------------|
| `name`    | —       | Name of the input                               |
| `label`   | None    | Text shown inside the field's border            |
| `date`    | None    | A `Calendar` the clock button sets to today too |
| `value`   | None    | Starting time: HH:MM or `{now}`                 |

```markdown
%% Calendar(visit_date, label=Date, value={today})
%% Time(start_time, label=Start time, date=visit_date, value={now})
```

Output: `"start_time": "07:32:00"` (HH:MM:SS). A time typed in has no
seconds; one set to now keeps them until it is changed. An incomplete time
counts as unanswered.

### Number

A box for a number. What is wrong with the number is said below the box as
it is typed, and buttons that save or hand over the answers refuse until it
is put right.

```text
%% Number(name, [label], [min], [max], [type], [step], [value], [spinner])
```

| Parameter | Default   | Meaning                                          |
|-----------|-----------|--------------------------------------------------|
| `name`    | —         | Name of the input                                |
| `label`   | None      | Text shown inside the box's border               |
| `min`     | None      | Lowest number allowed                            |
| `max`     | None      | Highest number allowed                           |
| `type`    | `integer` | `integer` for whole numbers, or `decimal`        |
| `step`    | `1`       | How far the spinner's buttons move the number    |
| `value`   | None      | Starting number, or `{random:1-25}` to pick one  |
| `spinner` | `no`      | `yes` for − and + buttons either side of the box |

```markdown
%% Number(cover, label=Percent cover, max=100)
%% Number(abundance, label=Abundance, min=0, spinner=yes)
%% Number(wind, label=Wind speed (kph), type=decimal)
```

Output: `"cover": 45`, a number: whole for `integer`. A number outside
`min` and `max`, or not whole for `integer`, is left out of the output.

### Location

A place on the earth, in decimal degrees: found by the device with the
locate button, or typed in. Some platforms need the app to ask for the
location; see [Quick Start](#quick-start).

```text
%% Location(name, [label], [auto], [show])
```

| Parameter | Default | Meaning                                               |
|-----------|---------|-------------------------------------------------------|
| `name`    | —       | Name of the input                                     |
| `label`   | None    | Text shown inside the field's border                  |
| `auto`    | `no`    | `yes` to find the location when shown, if it has none |
| `show`    | `yes`   | `no` not to draw the input at all; needs `auto=yes`   |

```markdown
%% Location(start_point, label=Transect start point)
%% Location(survey_location, label=Survey location, auto=yes, show=no)
```

The second records where the survey is made without asking, as Survey123
records the location of a survey whose form asks for none. A location that
`auto` cannot find is left empty without a word, as the user did not ask
for it.

Output: `"start_point": {"latitude": -35.2809, "longitude": 149.13,
"accuracy": 5.0}`, with `altitude` and `accuracy` when the device gives
them. `{start_point}` writes `latitude, longitude`.

### Dropdown

A dropdown list. Its options go between `-Begin` and `-End`, one per line.

```text
%% Dropdown-Begin(name, [label], [parent])
- option
- option
%% Dropdown-End
```

| Parameter | Default | Meaning                                           |
|-----------|---------|---------------------------------------------------|
| `name`    | —       | Name of the input                                 |
| `label`   | None    | Text shown inside the field's border              |
| `parent`  | None    | Input whose answer decides the options; see below |
| `value`   | None    | The option chosen to begin with                   |
| `search`  | `no`    | `yes` to choose from a list searched as one types |

```markdown
How do you usually travel to work?

%% Dropdown-Begin(travel)
- Walk
- Bike
- Public transport
%% Dropdown-End
```

Output: `"travel": "Public transport"`, the text of the chosen option.

#### Option Labels and Fields

An option may be saved as one value and shown as another, and carry
fields, such as a code for a database, written after ` | ` as `key=value`.
`label` is the text shown; `{name:key}` gives the field `key` of the option
chosen, and `{name:label}` its text.

```markdown
%% Dropdown-Begin(trap, label=Trap, search=yes)
- 0m-LC | label=0m – Cage 1 – Large | number=1 | type_id=7
- 0m-Ell | label=0m – Elliott 1 | number=1 | type_id=3
%% Dropdown-End

%% Variable(trap_type_id, calculate={trap:type_id})
```

Output: `"trap": "0m-LC"`, `"trap_type_id": "7"`. A list of hundreds of
sites or species is easier to choose from with `search=yes`, which opens a
list that narrows as one types, matching the labels as well as the values.

#### Cascading Dropdowns

With `parent`, the options follow the answer to another input. Group the
options under lines that name a value of the parent; a group is offered
while the parent has that value (for a checkbox parent, while that option is
ticked). Options above the first group are always offered.

```markdown
%% Dropdown-Begin(country, label=Country)
- Australia
- New Zealand
%% Dropdown-End

%% Dropdown-Begin(region, label=Region, parent=country)
Australia:
- New South Wales
- Victoria
New Zealand:
- Auckland
%% Dropdown-End

%% Dropdown-Begin(city, label=City, parent=region)
- Other
New South Wales:
- Sydney
Victoria:
- Melbourne
%% Dropdown-End
```

- A line starting with `-` and a space is an option; any other line names a
  group. The `:` after a group name is optional.
- A dropdown with no options to offer, such as `region` before a country is
  chosen, is disabled.
- When the parent changes, an answer that is no longer offered is cleared,
  and that change passes on in turn: changing `country` above clears both
  `region` and `city`.

### Slider

A slider for choosing a number.

```text
%% Slider(name, [min], [max], [value], [step])
```

| Parameter | Default | Meaning                                 |
|-----------|---------|-----------------------------------------|
| `name`    | —       | Name of the input                       |
| `min`     | `0`     | Lowest value; may be negative           |
| `max`     | `100`   | Highest value                           |
| `value`   | `min`   | Starting value                          |
| `step`    | `1`     | Distance between values; may be decimal |

```markdown
How would you rate your mood today?

%% Slider(mood, 0, 10, 5)

%% Slider(name=temperature, min=-5, max=5, step=0.5)
```

Output: `"mood": 7.0`. A slider always has a value, so it is always in the
output; if it is required, the user must move it at least once.

### Radio

One option of a question with a single answer. Consecutive `Radio` commands
with the same name form one question.

```text
%% Radio(name, value, [label], [hidden])
```

| Parameter    | Default | Meaning                                        |
|--------------|---------|------------------------------------------------|
| `name`       | —       | Name of the question                           |
| `value`      | —       | Saved in the output when this option is chosen |
| `label`      | `value` | Text shown next to the option                  |
| `hidden`     | None    | Id of a [hidden section](#hidden) to open      |
| `checked`    | `no`    | `yes` to choose the option to begin with       |
| `horizontal` | `no`    | `yes` to lay the options side by side          |

```markdown
Do you smoke?

%% Radio(smoker, daily, Yes (every day))
%% Radio(smoker, sometimes, "Yes, but not every day")
%% Radio(smoker, no, No)
```

A label that contains a comma must be quoted, as in the second line;
otherwise the text after the comma would be read as the next parameter.
When the value and label are the same, leave out the label:
`%% Radio(smoker, No)`. `horizontal=yes` on any option of the question
lays them all out side by side, wrapping onto more lines as needed:

```markdown
%% Radio(sample, Yes, horizontal=yes)
%% Radio(sample, No, checked=yes, horizontal=yes)
```

Output: `"smoker": "sometimes"`.

### Checkbox

One option of a question with any number of answers. Parameters as
[`Radio`](#radio).

```markdown
Which of these do you do each week?

%% Checkbox(exercise, run, Running)
%% Checkbox(exercise, swim, Swimming)
%% Checkbox(exercise, gym, Gym (weights or classes))
```

Output: `"exercise": ["run", "gym"]`. Left out if nothing is ticked.
`checked=yes` ticks an option to begin with.

## Linking Widgets

Widgets may depend on one another's answers. Each link is written once, as
a statement of how the widgets relate, and the survey keeps it true as the
answers change: nothing needs to be switched on or off by hand.

| Command                            | Effect                                |
|------------------------------------|---------------------------------------|
| [`Show`](#show)                    | Content shown while a condition holds |
| [`Hidden`](#hidden)                | Content shown while an option is on   |
| [`Dropdown`](#cascading-dropdowns) | Options that follow another answer    |
| [`Set`](#set)                      | An input filled in from other answers |

### Conditions

`Show` and `Set` take a condition, such as `smoker == yes`. A condition
tests the answers to one or more inputs, named by their names:

| Condition                  | Holds when                                     |
|----------------------------|------------------------------------------------|
| `smoker == yes`            | The answer is `yes`                            |
| `smoker != yes`            | The answer is not `yes`, or there is no answer |
| `age >= 18`                | The answer is 18 or more; also `>`, `<`, `<=`  |
| `start >= "12:00"`         | The time is noon or later                      |
| `travel in (bus, train)`   | The answer is one of those listed              |
| `notes contains "late"`    | The answer holds that text, whatever the case  |
| `plot == {last_plot}`      | The answer is that of another input            |
| `comments`                 | The input has an answer                        |
| `traps:count < 16`         | `{traps:count}` is under 16                    |
| `not smoker == yes`        | The test after `not` fails                     |
| `pet == yes and age >= 18` | Both tests hold                                |
| `pet == dog or pet == cat` | Either test holds                              |

`and` binds more tightly than `or`; use brackets to group tests, as in
`(pet == dog or pet == cat) and age >= 18`.

A test compares the stored value of an input: the `value` of a radio button
or checkbox (not its label), or the text of a dropdown option. Write a value
that contains spaces in quotes: `travel == "Public transport"`. Numbers such
as `-2.5` and dates such as `2026-12-31` need none.

| Input                | Compared as                                  |
|----------------------|----------------------------------------------|
| `InputSL`, `InputML` | Text, or numbers when both sides are numbers |
| `Radio`, `Dropdown`  | The chosen value                             |
| `Checkbox`           | Whether options are ticked; see below        |
| `Slider`             | A number                                     |
| `Calendar`           | A date written as YYYY-MM-DD                 |
| `Time`               | A time written as HH:MM or HH:MM:SS, quoted  |
| `Counts`             | Answered while any count is above 0          |

- For a checkbox group, `==` and `contains` hold while that option is
  ticked, `!=` while it is not, and `in` while any option listed is ticked.
  For a table of counts, `contains` holds while that row has a count.
- A value may refer to other inputs as `{name}`, alone or inside quotes, as
  a [`Set`](#set) value does, and is compared with what they hold at the
  time: `saved contains "{site}|{plot}"`.
- `name:format` tests the answer as `{name:format}` writes it: for example
  `records:distinct(trap) < 16` while fewer than 16 different traps are
  recorded, or `species:taxon == Reptile` while the species chosen has the
  field `taxon=Reptile`.
- A condition may name inputs anywhere in the survey: above or below it, on
  any page.
- An input in a closed section counts as unanswered. An unanswered input
  equals nothing, so only `!=` holds for it.
- Compare with `==`, not `=`: `smoker = yes` is read as a parameter named
  `smoker`, and an error box says so.
- A comma in a value must be escaped (`\,`), or the whole condition put in
  the other kind of quotes: `'travel == "Car, van"'`.

### Show

Content that is shown only while a condition holds.

```text
%% Show-Begin(when)
content
%% Show-End
```

| Parameter | Default | Meaning                                     |
|-----------|---------|---------------------------------------------|
| `when`    | —       | The [condition](#conditions) for showing it |

```markdown
Do you have a pet?

%% Radio(pet, yes, Yes)
%% Radio(pet, no, No)

%% Show-Begin(pet == yes)
What kind? Tick all that apply.

%% Checkbox(pet_kind, dog, Dog)
%% Checkbox(pet_kind, cat, Cat)
%% Checkbox(pet_kind, other, Something else)

%% Show-Begin(pet_kind == other)
%% InputSL(pet_other, label=What kind of pet?)
%% Show-End
%% Show-End

%% InputSL(age, label=Age)

%% Show-Begin(age >= 18 and pet == yes)
%% Radio(insured, yes, My pet is insured)
%% Radio(insured, no, My pet is not insured)
%% Show-End
```

- A section may hold any content, including rows and other sections.
- Inputs in a closed section are neither checked nor included in the
  output, and count as unanswered in other conditions. Their answers are
  kept, and count again if the section opens.
- A section in a row is one item, and takes no room while closed.

### Hidden

A section opened by the options that name it. It is a shorter way to write
a follow-up question for one option.

```text
%% Hidden-Begin(id)
content
%% Hidden-End
```

| Parameter | Default | Meaning                                 |
|-----------|---------|-----------------------------------------|
| `id`      | —       | Id that options refer to with `hidden=` |

```markdown
%% Radio(smoker, yes, Yes, hidden=smoking)
%% Radio(smoker, no, No)

%% Hidden-Begin(smoking)
How many cigarettes a day?

%% Slider(per_day, max=40)
%% Hidden-End
```

- The section is open while any option that names it is chosen or ticked.
  The example is the same as `%% Show-Begin(smoker == yes)`.
- Sections may be nested, and behave as [`Show`](#show) sections do.

### Set

A rule that fills in an input from other answers. It shows nothing.

```text
%% Set(name, value, [when])
```

| Parameter | Default | Meaning                                              |
|-----------|---------|------------------------------------------------------|
| `name`    | —       | Name of the input to fill in                         |
| `value`   | —       | Value to give it; `{other}` is the answer to `other` |
| `when`    | Always  | When it applies; see [conditions](#conditions)       |

The rule runs whenever an input named in `when` or in `value` changes and
`when` then holds. It does not run when the survey opens, and it does not
lock the input: people may change what it filled in, until it runs again.

```markdown
%% Dropdown-Begin(plan, label=Plan)
- Basic
- Premium
%% Dropdown-End

%% InputSL(price, label=Price per month)
%% Slider(sessions, 0, 12)

%% Set(price, $10, plan == Basic)
%% Set(price, $35, plan == Premium)
%% Set(sessions, 12, plan == Premium)

%% InputSL(given_name, label=Given name)
%% InputSL(family_name, label=Family name)
%% InputSL(full_name, label=Full name)

%% Set(full_name, {given_name} {family_name})
```

| Input                | Value                                              |
|----------------------|----------------------------------------------------|
| `InputSL`, `InputML` | Any text                                           |
| `Radio`, `Dropdown`  | One of the values it offers                        |
| `Checkbox`           | Values to tick, separated by commas: `"gym, pool"` |
| `Slider`             | A number; kept between `min` and `max`             |
| `Calendar`           | A date written as YYYY-MM-DD                       |

- `""` clears the input; a slider cannot be cleared.
- `{today}` is the date as YYYY-MM-DD and `{now}` the time as HH:MM:SS,
  when the rule runs. No input may be named `today` or `now`.
- `{other|text}` gives `text` when `other` is unanswered or empty, as
  `{site|?}` does.
- `{other:format}` writes an answer in another way; see
  [Formats](#formats).
- `{random:1-25}` is a whole number picked at random from 1 to 25.
- In `{other}`, a number is written without a trailing `.0`, a date as
  YYYY-MM-DD and ticked options separated by a comma and a space; an
  unanswered input gives nothing.
- A value the input cannot take is shown in an error box when it is written
  out, and skipped when it comes from `{other}`.
- A change made by a rule may set off other rules. Each rule runs at most
  once for each change, so rules that set each other cannot loop. A rule
  cannot depend on the input it sets.
- A rule inside a closed section does not run. Otherwise it may be written
  anywhere.

### Formats

`{name:format}`, in a value, a note, a review or a condition, writes an
answer in another way. Text in the table means `InputSL`, `InputML` and
`Variable`.

| Input      | Format            | Gives                                     |
|------------|-------------------|-------------------------------------------|
| Text       | `unique`          | Distinct items, A to Z, with commas       |
|            | `lines`           | The same, one per line                    |
|            | `count`           | How many distinct items there are         |
| `Dropdown` | `label`           | The text shown for the option chosen      |
|            | a field's key     | That field of the option chosen           |
| `Counts`   | `rows`            | How many rows have a count                |
|            | `total`           | The counts added up                       |
|            | `table`           | A table of the rows with a count          |
| `Repeat`   | `count`           | The number of records                     |
|            | `list(field)`     | Answers to `field`, in order, with commas |
|            | `unique(field)`   | Distinct answers, A to Z, with commas     |
|            | `distinct(field)` | How many distinct answers there are       |
|            | `sum(field)`      | The answers added up                      |

See [Counts](#counts) for more on its formats.

### Variable

An answer the survey works out rather than asks, such as a code for a
database. It shows nothing; `Set` rules fill it in, or `calculate` works it
out, and it is in the output like any answer.

```text
%% Variable(name, [value], [output], [calculate])
```

| Parameter   | Default | Meaning                                           |
|-------------|---------|---------------------------------------------------|
| `name`      | —       | Name of the input                                 |
| `value`     | None    | Value it starts with                              |
| `output`    | `yes`   | `no` leaves it out of the output                  |
| `calculate` | None    | Worked out afresh from other answers, as `{name}` |

```markdown
%% Variable(cloud_code, 99)
%% Set(cloud_code, 1, cloud == Clear)
%% Set(cloud_code, 2, cloud == Overcast)
%% Set(cloud_code, 99, not cloud)
```

With `calculate`, the variable always holds what its value works out to
from the answers as they stand, as a calculation of a Survey123 form does:
it cannot get out of step, even with answers read back from an earlier
session.

```markdown
%% Calendar(visit_date, label=Date)
%% Variable(survey_date, calculate={visit_date})
%% Variable(species_seen, output=no, calculate="{plot_1:list(species)}, {plot_2:list(species)}")

%% Note-Begin
**Species seen:** {species_seen:unique|none yet}
%% Note-End
```

A variable may also hold something only the app knows, such as what it has
already saved, which the app gives in [`values`](#giving-values) for
conditions to test:

```markdown
%% Variable(saved_plots, output=no)

%% Show-Begin(saved_plots contains {plot})
**This plot has already been saved.**
%% Show-End
```

### Confirm

A question asked before an answer changes. If the user says no, the answer
stays as it was. It shows nothing.

```text
%% Confirm(name, message, [when], [title], [yes], [no])
```

| Parameter | Default        | Meaning                                |
|-----------|----------------|----------------------------------------|
| `name`    | —              | Input whose change is asked about      |
| `message` | —              | The question                           |
| `when`    | Always         | When to ask, checked before the change |
| `title`   | `Change name?` | Heading of the dialogue                |
| `yes`     | `Continue`     | Button that makes the change           |
| `no`      | `Cancel`       | Button that keeps the answer           |

```markdown
%% Confirm(study, "Changing the study clears the counts. Continue?", birds,
  title=Change the study?)
```

It asks when a dropdown, radio button, checkbox or date is changed by the
user, not when a rule or button changes the answer.

## Lists and Tables

### List

Items written once, for a [`Counts`](#counts) table to use. It shows
nothing. As with a [cascading dropdown](#cascading-dropdowns), the items may
be grouped under the values of a `parent` input.

```text
%% List-Begin(name, [parent])
- item | key=value | key=value
%% List-End
```

| Parameter | Default | Meaning                                  |
|-----------|---------|------------------------------------------|
| `name`    | —       | Name other commands refer to the list by |
| `parent`  | None    | Input whose answer decides the items     |

An item may carry fields after ` | `, written `key=value`. A table copies
the fields of its columns into its output, e.g. a code for each column.

### Counts

A table with a row for each item of one list and a column for each item of
another, in which a count is entered for each cell. Rows may be added from
a third list, searched as one types, or typed in.

```text
%% Counts(name, rows, columns, [add], ...)
```

| Parameter    | Default                   | Meaning                           |
|--------------|---------------------------|-----------------------------------|
| `name`       | —                         | Name of the input                 |
| `rows`       | —                         | List of rows always in the table  |
| `columns`    | —                         | List of the columns               |
| `add`        | None                      | List of rows that may be added    |
| `label`      | `Item`                    | Heading of the first column       |
| `unit`       | `rows`                    | Name for a row in the summary     |
| `warn`       | None                      | Mark and list counts above this   |
| `warn_label` | `⚠ High counts:`          | Words before the counts listed    |
| `arrows`     | Always                    | When each count has step arrows   |
| `search`     | `Add a row from the list` | Heading of the search, with `add` |
| `other`      | None                      | Heading of a box to type a row in |
| `added`      | `Added rows`              | Heading above the rows added      |

```markdown
%% List-Begin(species, parent=site)
Wetland:
- Pacific Black Duck
- Eurasian Coot
Woodland:
- Galah
%% List-End

%% List-Begin(bands)
- <25m | id=5 | description=<25 m radius
- >25m | id=6 | description=>25 m radius
%% List-End

%% Counts(birds, rows=species, columns=bands, label=Species, unit=spp,
  warn=50, other=Add another species)
```

```json
"birds": {
  "columns": [{"label": "<25m", "id": "5", "description": "<25 m radius"}, ...],
  "added": ["Emu"],
  "unlisted": ["Emu"],
  "counts": [{"row": "Galah", "column": "<25m", "count": 3}]
}
```

- `unlisted` holds the rows added that are on neither list, i.e. typed in.
- When the parent of a list changes, the table is emptied.
- A row added without a count stops `save`, `submit` and `callback`
  buttons until it has one or is removed.
- A *Data only* switch shows only the rows with a count.
- In a value or a [review](#review), `{birds:rows}` is the number of rows
  with a count, `{birds:total}` the sum of the counts, and `{birds:table}`
  a markdown table of the rows with a count, in alphabetical order, with
  each count in bold and `–` where there is none. The table is empty when
  there are no counts, so `{birds:table|Nothing recorded}` gives the words
  instead.

## Records

### Repeat

Records of the same questions, each answered on its own, such as one for
each animal seen or each trap checked: the repeats of a Survey123 form. One
record is shown at a time, in a box with its title, its number, buttons to
go to the record before or after, and a button to delete it; *Add a record*
adds another.

```text
%% Repeat-Begin(name, [label], [colour], [add], [keep])
questions
%% Repeat-End
```

| Parameter | Default        | Meaning                                       |
|-----------|----------------|-----------------------------------------------|
| `name`    | —              | Name of the input                             |
| `label`   | `name`         | Title of each record; may use `{name}`        |
| `colour`  | None           | Background of the box, as `#rrggbb`           |
| `add`     | `Add a record` | Text on the button that adds a record         |
| `keep`    | `no`           | `yes` to output records not filled in as well |

```markdown
%% Dropdown-Begin(site, label=Site)
- 100
- 101
%% Dropdown-End

%% Repeat-Begin(stags, label=Stag: tree {tree}, colour=#fdf8e1)
%% Dropdown-Begin(tree, label=Tree, parent=site, search=yes)
100:
- 100-1
- 100-2
101:
- 101-1
%% Dropdown-End
%% Number(abundance, label=Abundance, spinner=yes)
%% Show-Begin(abundance > 0)
%% Time(emerged, label=Time of emergence)
%% Show-End
%% Repeat-End
```

- The questions of a record may be any inputs, sections, rows, rules and
  notes, but not a page break. Their names belong to the record, so two
  repeats may use the same names, and a name may be used again outside.
- A condition, rule, option list or title in a record reads the record's
  answers first, and the survey's for a name the record does not have, as
  `site` above: a new site clears the trees chosen in every record.
- A blank record is shown to begin with. Only records the user has filled
  in are output, unless `keep=yes`: then every record is output, a blank
  one with whatever it starts with (its defaults, or `{}`), as Survey123
  sends the first record of a repeat however little of it is answered.
  Deleting a record that has answers asks first.
- [Formats](#formats) such as `{stags:count}` and conditions such as
  `stags:count < 3` read the records filled in.
- What is wrong with a record, such as a [number](#number) too high, stops
  `save`, `submit` and `callback` buttons, naming the record.

Output: a list of the records' answers, in order:

```json
"stags": [
  {"tree": "100-1", "abundance": 2, "emerged": "19:52:00"},
  {"tree": "100-2", "abundance": 0}
]
```

### RepeatTable

The records of a repeat as a table, one row for each record filled in, as
the summaries of Survey123 forms show them. Tapping a row shows that record.
Each line of the body is a column: the name of a question of the records,
followed by fields.

```text
%% RepeatTable-Begin(name, [empty])
- field | heading=Heading | missing=text | width=1
%% RepeatTable-End
```

| Parameter | Default                 | Meaning                         |
|-----------|-------------------------|---------------------------------|
| `name`    | —                       | Name of the repeat              |
| `empty`   | `Nothing recorded yet.` | Shown when there are no records |

| Field     | Default | Meaning                                    |
|-----------|---------|--------------------------------------------|
| `heading` | `field` | Heading of the column                      |
| `missing` | Empty   | Shown where the record has no answer       |
| `width`   | `1`     | The share of the width, against the others |

```markdown
%% RepeatTable-Begin(stags)
- tree | heading=Tree | width=2
- emerged | heading=Time | missing=None | width=2
- abundance | heading=# | missing=0 | width=1
%% RepeatTable-End
```

## Buttons

### Button

A button that checks the answers and then saves, sends or hands them over.

```text
%% Button([label], [type], [target])
```

To require answers, use the block form and list the required names, one per
line:

```text
%% Button-Begin([label], [type], [target])
- name
- name
%% Button-End
```

| Parameter | Default         | Meaning                                       |
|-----------|-----------------|-----------------------------------------------|
| `label`   | `Save`          | Text on the button                            |
| `type`    | `save`          | `save`, `submit`, `callback` or `set`         |
| `target`  | None            | File name, URL or action; see the types below |
| `confirm` | None            | A question to ask first                       |
| `when`    | Always          | When to ask the question                      |
| `title`   | `Are you sure?` | Heading of the question                       |
| `yes`     | `Continue`      | Button that goes ahead                        |
| `no`      | `Cancel`        | Button that goes back                         |
| `style`   | Raised          | `primary`, `secondary`, `success` or `danger` |
| `mark`    | `yes`           | `no` hides *(Required)* on the inputs listed  |
| `review`  | None            | A [`Review`](#review) to show before acting   |
| `message` | None            | Words shown afterwards; may use `{name}`      |

| Type       | Action                                                         |
|------------|----------------------------------------------------------------|
| `save`     | Hands the answers to `onSave`; without it, saves a JSON file   |
| `submit`   | POSTs the answers to a URL as JSON                             |
| `callback` | Gives the answers to `onSubmit`; with a target, to `onAction`  |
| `set`      | Only gives the answers listed; with a target, tells `onAction` |

Without a `target`, `save` names the file after `title` and `submit` uses
`submitUrl`.

```markdown
%% Button(Save)

%% Button-Begin(Send, submit, https://example.org/api/responses)
- full_name
- smoker
- per_day
%% Button-End
```

The list of a block may also give answers, one `name = value` per line, as
a [`Set`](#set) value is written. An answer followed by `when` and a
[condition](#conditions) is given only while the condition holds; quote a
value that contains the word `when`. Values lose surrounding spaces.

```markdown
%% Button-Begin(Next plot, set, next_plot, confirm=Clear the counts?,
  when=birds, message=Ready for the next plot.)
- birds = ""
- plot = ""
- start_time = {now}
%% Button-End

%% Button-Begin(Save, callback, save, review=check, confirm=Nothing seen?,
  when=not birds)
- site
- comments = "{comments} Nothing seen" when not comments contains "nothing seen"
%% Button-End
```

When pressed, a button:

1. checks the required inputs;
2. for `save`, `submit` and `callback`, checks that no input has a problem,
   such as a row of counts with no count;
3. asks its question, if `when` holds;
4. gives its answers;
5. shows its review, if any, from which the user may go back;
6. acts;
7. shows its message, if any.

Required inputs show *(Required)*. If one is unanswered when the button is
pressed, it shows *This field is required.* and nothing happens. A required
input in a closed section is not checked, so `per_day` above is
required only from smokers. A listed name that matches no input is reported
under the button.

### Review

Markdown shown in a dialogue before a button that names it acts, so that the
answers can be checked. It shows nothing where it is written, and may be
written anywhere.

```text
%% Review-Begin(name, [title], [yes], [no])
...
%% Review-End
```

| Parameter | Default    | Meaning                 |
|-----------|------------|-------------------------|
| `name`    | —          | Name a button gives     |
| `title`   | `Review`   | Heading of the dialogue |
| `yes`     | `Continue` | Button that goes ahead  |
| `no`      | `Cancel`   | Button that goes back   |

In the markdown, `{name}` stands for an answer, written as a [`Set`](#set)
value is, when the button is pressed:

```markdown
%% Review-Begin(check, title=Review before saving, yes=Confirm & Save,
  no="Cancel, let me edit")
**{site|?} – Plot {plot|?} — {birds:rows} spp, {birds:total} total**

{birds:table|No birds recorded}
%% Review-End
```

## Layout

### Description

Markdown inside a grey box. Commands inside are shown as text, not run.

```text
%% Description-Begin
markdown
%% Description-End
```

```markdown
%% Description-Begin
Over the **last 2 weeks**, how often have you been bothered by the
following problems?
%% Description-End
```

### Note

Markdown that shows answers as they change, written `{name}` as in a
[review](#review), with any [format](#formats). It may stand plainly among
the questions, or in a box that says something is wrong.

```text
%% Note-Begin([style])
markdown
%% Note-End
```

| Parameter | Default | Meaning                                       |
|-----------|---------|-----------------------------------------------|
| `style`   | `plain` | `plain`, or a box: `info`, `warning`, `error` |

```markdown
%% Note-Begin
**Traps checked:** {traps:unique(trap)|none yet}
%% Note-End

%% Show-Begin(traps:distinct(trap) < 16)
%% Note-Begin(style=error)
Have you checked all deployed traps?
%% Note-End
%% Show-End
```

### Group

Questions in a box with a title bar, on a background colour if given, as
the groups of a Survey123 form are. Tapping the title folds the box away
and opens it again.

```text
%% Group-Begin([title], [colour], [collapsed])
content
%% Group-End
```

| Parameter   | Default | Meaning                                              |
|-------------|---------|------------------------------------------------------|
| `title`     | None    | Text of the title bar; may show answers, as `{name}` |
| `colour`    | None    | Background, as `#rrggbb`; toned down in a dark theme |
| `collapsed` | `no`    | `yes` to start folded away                           |

```markdown
%% Group-Begin(title=Site {site|?}: Mammal trapping, colour=#fefbe8)
%% Number(elliotts, label=Elliotts deployed, value=10)
%% Number(cages, label=Cages deployed, value=6)
%% Group-End
```

Widgets in a group fill its width, as they do in a [cell](#cell). A group
may hold anything but a page break, including rows, repeats and other
groups.

### Headings

Plain text in a heading size from `H1` (largest) to `H6`.

```text
%% H1(text, [align])
```

| Parameter | Default | Meaning                                 |
|-----------|---------|-----------------------------------------|
| `text`    | —       | The heading; quote it if it has a comma |
| `align`   | `left`  | `left`, `right`, `center` or `justify`  |

```markdown
%% H2(About You)
%% H3(Part 1, center)
%% H6("Hancock Library, ANU", right)
%% H1(😭 ☹️ 🙂 😄, justify)
```

`justify` spreads words, or characters if there are no spaces, across the
full width: the last line makes a scale to put above a slider.

### Align

Plain text, aligned.

```text
%% Align(text, align)
```

| Parameter | Default | Meaning                                |
|-----------|---------|----------------------------------------|
| `text`    | —       | The text; quote it if it has a comma   |
| `align`   | —       | `left`, `right`, `center` or `justify` |

```markdown
%% Align(Thank you for taking part., right)
%% Align(12345, justify)
```

### Popup

A button that opens markdown in a dialogue, such as help. A label of `?`
makes a round help button.

```text
%% Popup-Begin([label], [title], [close])
markdown
%% Popup-End
```

| Parameter | Default | Meaning                         |
|-----------|---------|---------------------------------|
| `label`   | `?`     | Text on the button              |
| `title`   | `Help`  | Heading of the dialogue         |
| `close`   | `Close` | Button that closes the dialogue |

### Row

Widgets side by side on one line.

```text
%% Row-Begin([gap], [align])
content
%% Row-End
```

| Parameter | Default | Meaning                                         |
|-----------|---------|-------------------------------------------------|
| `gap`     | `16`    | Space between items, in pixels: `16` or `16px`  |
| `align`   | `top`   | Vertical alignment: `top`, `center` or `bottom` |

Each widget in the row is one item, and the items share the row's width
equally. Text between two commands is one item, however many lines it has.
To set an item's width, or to put several widgets in one item, use a
[`Cell`](#cell); to add blank space, use a [`Spacer`](#spacer).

```markdown
%% Row-Begin
%% InputSL(given_name, label=Given name)
%% InputSL(family_name, label=Family name)
%% Calendar(birth_date, label=Date of birth)
%% Row-End
```

- A row is as wide as the rest of the content. Widgets in a row fill their
  item instead of taking their usual width.
- Inputs in a row work as they do anywhere else: they may be required, may
  open sections, and are in the output in document order.
- A `Show` or `Hidden` section in a row is one item, and takes no room
  while closed.
- A row cannot contain a `PageBreak`.

### Cell

One item of a row, with its width. A cell must be directly inside a
[`Row`](#row); widgets in it are placed one above the other.

```text
%% Cell-Begin([width])
content
%% Cell-End
```

| Parameter | Default | Meaning                                   |
|-----------|---------|-------------------------------------------|
| `width`   | `auto`  | A percentage, pixels or `auto`; see below |

| Width   | Meaning                                                |
|---------|--------------------------------------------------------|
| `50%`   | A percentage of the row's width, not counting the gaps |
| `200px` | A fixed width in pixels; `200` means the same          |
| `auto`  | An equal share of the space the other items leave      |

```markdown
%% Row-Begin(align=center)
%% Cell-Begin(30%)
How many hours did you sleep last night?
%% Cell-End
%% Cell-Begin(auto)
%% Slider(sleep_hours, max=12, step=0.5)
%% Cell-End
%% Row-End
```

The percentages in a row may add up to at most 100%. If the percentage
and pixel widths are together wider than the row, for example on a narrow
screen, they shrink in proportion so that the row fits, and `auto` items
get no room. A cell may contain another row.

### Spacer

Blank space.

```text
%% Spacer([size])
```

| Parameter | Default   | Meaning                     |
|-----------|-----------|-----------------------------|
| `size`    | See below | Width in a row; else height |

In a row, a spacer is horizontal: `size` is a width written as for a
[`Cell`](#cell), and defaults to `auto`, so a spacer without a size pushes
the items on either side of it apart. The row's `gap` still separates a
spacer from its neighbours.

Elsewhere, a spacer is vertical: `size` is a height in pixels, and defaults
to one line, as for [`EmptyLine`](#emptyline).

```markdown
%% Row-Begin
%% Cell-Begin(200px)
%% Button(Save)
%% Cell-End
%% Spacer
%% Cell-Begin(200px)
%% Button(Send, submit)
%% Cell-End
%% Row-End

%% Spacer(48px)
```

### EmptyLine

A line of vertical space. No parameters.

```markdown
%% EmptyLine
```

### PageBreak

Starts a new page. *Previous*, *Next* and page-number buttons appear when
there is more than one page; answers are kept when moving between pages,
and the new page is shown from its top.

```text
%% PageBreak([when])
```

| Parameter | Default | Meaning                                           |
|-----------|---------|---------------------------------------------------|
| `when`    | Always  | The [condition](#conditions) for showing the page |

```markdown
%% InputSL(full_name)

%% PageBreak

%% Slider(mood, 0, 10)

%% PageBreak(when=pet == yes)

%% Show-Begin(pet == yes)
%% InputSL(pet_name, label=Pet's name)
%% Show-End
```

A page whose condition does not hold is skipped, and its number is not
shown. `when` decides only whether the page is shown: put its content in a
[`Show`](#show) section with the same condition, as above, so that its
inputs are neither checked nor output while it is skipped.

### Menu

A menu of surveys kept in the same file. Each item opens the `## Title`
section with the same title, up to the next `##` heading. A page with a menu
shows only the content up to the menu.

```text
%% Menu-Begin
- Title
- Title
%% Menu-End
```

```markdown
%% Menu-Begin
- Wellbeing Check
- Sleep Diary
%% Menu-End

## Wellbeing Check

%% Slider(mood, 0, 10)

## Sleep Diary

%% Slider(hours_asleep, max=12, step=0.5)
```

Opening a section is up to your app; see
[Using the Widget](#using-the-widget).

### Slot

A widget of the app's own, given in the widget's `slots` parameter. It lets
a survey place a part the app draws itself, such as a table of counts, among
its questions.

```text
%% Slot(name)
```

| Parameter | Default | Meaning                          |
|-----------|---------|----------------------------------|
| `name`    | —       | The key of the widget in `slots` |

```markdown
%% H2(Bird Observations)

%% Slot(observations)

%% InputML(comments, label=Comments)
```

A slot is as wide as the other content, or fills its item in a row. A name
the app gives no widget for is shown in an error box. The widget belongs to
the app: its answers are not in the output, and conditions cannot refer to
it.

## Media

Media files are read from `assets/markdown/media` unless set otherwise (see
[Loading from Files](#loading-from-files)). List the folder under
`flutter: assets:` in your `pubspec.yaml`. Video uses `media_kit` and audio
uses `audioplayers`; on Linux, install the system libraries listed in
[Quick Start](#quick-start).

The file name always goes in quotes, so that spaces, commas, brackets and
`=` in it are read as part of the name. Separate folders inside the media
folder with `/`.

```markdown
%% Image("clinic.jpg")
%% Image("photos/Clinic entrance (2026).jpg", width=400)
```

Escapes still work inside the quotes, so write `\"` for a quote in a file
name. Do not separate folders with `\`: `\n` in a name such as
`photos\new.jpg` would become a line break.

### Image

```text
%% Image("file", [width], [height])
```

| Parameter | Default | Meaning                             |
|-----------|---------|-------------------------------------|
| `file`    | —       | File in the media folder, in quotes |
| `width`   | None    | Width in logical pixels             |
| `height`  | None    | Height in logical pixels            |

The image is never wider than the content and keeps its aspect ratio.

```markdown
%% Image("clinic.jpg")
%% Image("clinic.jpg", width=400)
```

### Video

A video player with play, pause and seek controls.

```text
%% Video("file")
```

```markdown
%% Video("instructions.mp4")
```

### Audio

An audio player with play, pause, stop and seek controls.

```text
%% Audio("file")
```

```markdown
%% Audio("question.mp3")
```

### Timer

A countdown timer with *Start*, *Pause* and *Reset* buttons.

```text
%% Timer(time)
```

| Parameter | Default | Meaning                                          |
|-----------|---------|--------------------------------------------------|
| `time`    | —       | `1h30m0s`, `45m`, `30s`, or seconds such as `90` |

```markdown
%% Timer(2m)
```

The block form is a button that starts a countdown once the inputs listed
are answered, giving the answers listed as `name = value` as it starts.
While it runs, a bar pinned to the top of the scrolling survey shows the
time left, with *Pause* and *Cancel*; it turns amber in the last minute and
red when the time is up, when a dialogue says so and an alarm sounds. The
count is kept with the answers, so it runs on while the survey is not
shown, and `name = ""` in a button stops it.

```text
%% Timer-Begin(name, time, [label], [running], [title], [done], [notice],
  [message], [alarm])
- required_name
- name = value
%% Timer-End
```

| Parameter | Default           | Meaning                                 |
|-----------|-------------------|-----------------------------------------|
| `name`    | —                 | Name of the input holding the count     |
| `time`    | —                 | Length, as for the one-line form        |
| `label`   | `Start`           | Text on the button                      |
| `running` | `Running…`        | Text on the button while the count runs |
| `title`   | `Time left`       | Text in the bar                         |
| `done`    | `Time's up!`      | Text in the bar and dialogue at the end |
| `notice`  | `The time is up.` | Message of the dialogue                 |
| `message` | Lists the inputs  | Shown when inputs listed are unanswered |
| `alarm`   | `yes`             | `no` for no sound                       |

```markdown
%% Timer-Begin(survey_timer, 5m, label=Start survey, title=Survey time)
- site
- start_time = {now}
%% Timer-End
```

Output: `"survey_timer": {"state": "running", "ends": "2026-12-15T21:05:00.000Z"}`;
`paused` with `remaining` seconds, or `done`.

## Output

Buttons produce one JSON object: the answers of all inputs that are answered
and not in a closed section, keyed by name, in document order.

```json
{
  "full_name": "Alex Lee",
  "last_visit": "2026-11-30",
  "travel": "Bike",
  "mood": 7.0,
  "smoker": "yes",
  "per_day": 5.0,
  "exercise": ["run", "gym"]
}
```

## Using the Widget

### Widget Parameters

| Parameter            | Purpose                                          |
|----------------------|--------------------------------------------------|
| `content`            | The markdown to show                             |
| `title`              | Survey title; also the default saved file name   |
| `submitUrl`          | URL for `submit` buttons without a `target`      |
| `onSubmit`           | Receives the answers from `callback` buttons     |
| `onMenuItemSelected` | Called with the title and content of a menu item |
| `initialResponses`   | Answers to start with; see below                 |
| `onChanged`          | Receives the answers whenever one changes        |
| `slots`              | Widgets shown by [`Slot`](#slot), by name        |
| `onAction`           | Receives a button's target and the answers       |
| `onSave`             | Saves what `save` buttons hand over              |
| `values`             | Answers the app gives as the survey runs         |
| `contentWidthFactor` | Share of the width content takes (default 0.6)   |

### Keeping Answers

An app can keep the answers as they are given, and start the survey with
them again later, e.g. to finish it after a restart:

```dart
MarkdownWidgetBuilder(
  content: markdown,
  title: 'Wellbeing Check',
  initialResponses: saved,
  onChanged: (responses) => saved = responses,
)
```

- `initialResponses` takes answers written as in the [output](#output). It
  is read when the widget is first built; to start again with other
  answers, give the widget a new `key`. Answers that match no input, or are
  not valid for their input, are ignored, and rules do not run for them.
- `onChanged` is called after each change, including one made by a rule or
  by options that are no longer offered, with the same answers a button
  collects. It is also called once as the survey is first built, with the
  answers it starts with, including those it gives itself, such as a
  `value` of `{today}`.

### Saving in the App

A survey's `save` buttons hand their answers to the app when it gives
`onSave`, so that the app decides where and how they are kept: it may ask
whether to upload them to a server or keep them on the device, turn them
into a format of its own, or both. The button first checks the answers,
asks its question and shows its review, and once `onSave` returns true it
shows its `message`; returning false, as when the user cancels, leaves the
survey as it was.

```dart
MarkdownWidgetBuilder(
  content: markdown,
  title: 'Spotlighting',
  onSave: (output) async {
    final where = await askWhereToSave(context);
    if (where == null) return false;
    await where.save('survey.json', output.json);
    return true;
  },
)
```

`SurveyOutput` holds the survey's `title`, the button's `target`, the
`responses` as the [output](#output) writes them, the moment they were
handed over (`createdAt`) and the same answers as JSON text (`json`).
Without `onSave`, a `save` button saves the JSON file itself.

### Giving Values

An app may give inputs answers while the survey runs, most often a
[`Variable`](#variable) with `output=no` that holds something only the app
knows. A list gives a variable a set of values, which `==` and `contains`
test:

```dart
MarkdownWidgetBuilder(
  content: markdown,
  title: 'Bird Survey',
  values: {'saved_plots': store.plotsSavedToday()},
)
```

- `values` is taken up when the widget is first built, and again each time
  the app gives a new map, e.g. when what it has saved changes. Answers are
  written as in the [output](#output).
- A value sets off rules and opens or closes sections as an answer the user
  gave would, and `onChanged` reports the change after the survey is
  rebuilt.
- A value for an input the survey does not have waits until it has one.

### Listing the Inputs

`surveyFields` reads the inputs of a survey from its markdown without
showing it, in document order, with the questions of each repeat: e.g. to
lay out a table of the answers of many surveys.

```dart
for (final field in surveyFields(markdown)) {
  print('${field.name} (${field.command}) ${field.fields}');
}
```

Each `SurveyField` has the input's `name`, the `command` that makes it,
its `label` and, for a repeat, the `fields` of its records. Variables with
`output=no` are left out.

### Reading and Writing Forms

Tools that edit forms, such as a form designer, can read and write the
markdown by the rules the widget follows, from a library of its own:

```dart
import 'package:markdown_widget_builder/syntax.dart';
```

It is kept apart from the widgets because some of its names, such as
`Comparator`, are also in `dart:core`. Code under `lib/src` may change in any
version; this library is the part to rely on.

- `parseDocument` splits markdown into text and commands as the widget
  reads it: a `TextNode`; a `CommandNode` with the command's `definition`,
  its `arguments` and, for a block, its `body`; or an `InvalidCommandNode`
  with the `message` the widget would show. Call it again on the body of a
  block whose definition `parsesBody`.
- `commandDefinitions` lists every command with its parameters, and
  `findCommand` finds one by name.
- `writeCommand`, `writeArgument`, `writeItemFields` and `writeActionLine`
  write commands, arguments, list items and the lines of a button or timer
  that read back the same, with quotes only where they are needed.
  `readActionLine` reads such a line.
- `parseCondition` and `writeCondition` read and write
  [conditions](#conditions). `ValueTemplate` finds the inputs that text
  such as `{site}` refers to.
- `isIdentifier`, `parseColour`, `parseTimeString`, `CellWidth.tryParse`
  and `tryParsePixels` check values as the commands do.

```dart
final slider = findCommand('Slider').definition;
final markdown = writeCommand(slider, {'name': 'age', 'max': '120'});
// %% Slider(age, max=120)

for (final node in parseDocument(markdown)) {
  if (node case CommandNode(:final definition, :final arguments)) {
    print('${definition.name}: ${arguments['max']}');
  }
}
```

### Opening Menu Items

```dart
MarkdownWidgetBuilder(
  content: markdown,
  title: 'Surveys',
  onMenuItemSelected: (title, content) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: SingleChildScrollView(
            child: MarkdownWidgetBuilder(content: content, title: title),
          ),
        ),
      ),
    );
  },
)
```

### Loading from Files

Surveys and media can be read from a folder on disk instead of the app's
assets, so they can change without rebuilding the app. Give the paths in
`assets/markdown/md_config.json`:

```json
{
  "markdown": { "path": "surveys/wellbeing.md" },
  "media": { "path": "surveys/media" }
}
```

Relative paths start from the folder that holds the app (on mobile, the
app's documents folder). Empty paths or missing files fall back to
`assets/markdown/surveys.md` and `assets/markdown/media`.

```dart
final config = await loadConfigFromAssets();
await loadMediaFiles(config.media.path);
final markdown = await loadMarkdownContent(config.markdown.path);
```

Except on the web, `watchFileChanges` reloads the survey whenever its file
is saved. The [example app](example/lib/main.dart) puts this together; its
[README](example/README.md) covers the configuration in detail.

### Testing Submissions

The example folder has a small server that prints what it receives. It needs
Python with `flask` and `flask_cors`:

```bash
cd example
make server
```

It accepts POST requests at `http://127.0.0.1:8081/receive-json`.

## Upgrading from 0.0.13

Version 0.0.14 reads commands with a new parser. Most inputs work as they
are, but headings, aligned text, dropdowns and some other old forms must be
rewritten. These now show an [error box](#errors) where they are written,
instead of being guessed at or silently dropped, so open each page of an old
survey and fix any red boxes.

<!-- markdownlint-disable MD013 -->

### No Longer Supported

| Feature                          | Before 0.0.14                               | From 0.0.14                                                |
|----------------------------------|---------------------------------------------|------------------------------------------------------------|
| Command names in any letter case | `%% inputsl(name)`                          | `%% InputSL(name)`                                         |
| Spaces or symbols in input names | `%% InputSL(Your Name)`                     | `%% InputSL(your_name, label=Your Name)`                   |
| Spaces or symbols in hidden ids  | `%% Hidden-Begin(Hidden 1)`                 | `%% Hidden-Begin(hidden_1)`                                |
| Button types as numbers          | `%% Button(Save, 0)`                        | `%% Button(Save, save)`                                    |
|                                  | `%% Button(Send, 1, https://…)`             | `%% Button(Send, submit, https://…)`                       |
|                                  | `%% Button(Done, 2)`                        | `%% Button(Done, callback)`                                |
| Unknown button types             | `%% Button(Go, sav)` saved the file         | Error box: unknown button type                             |
| Times that cannot be read        | `%% Timer(soon)` counted 0 seconds          | Error box: invalid time                                    |
| `AlignJust` and `H1Just`         | In the old README, but never worked         | `%% Align(text, justify)`                                  |
| Headings as blocks               | `%% H2-Begin About You %% H2-End`           | `%% H2(About You)`                                         |
| Alignment in the command name    | `%% H3Center-Begin Part 1 %% H3-End`        | `%% H3(Part 1, center)`                                    |
|                                  | `%% AlignRight-Begin Bye %% AlignRight-End` | `%% Align(Bye, right)`                                     |
| Dropdown options below the line  | `%% Dropdown(travel)` + `- Walk`            | `%% Dropdown-Begin(travel)` + `- Walk` + `%% Dropdown-End` |
| Media file names without quotes  | `%% Image(clinic.jpg)`                      | `%% Image("clinic.jpg")`                                   |

The rules for names and ids are in [Names and Ids](#names-and-ids).

### Changed Behaviour

| Area                              | Before 0.0.14                                       | From 0.0.14                                    |
|-----------------------------------|-----------------------------------------------------|------------------------------------------------|
| Mistyped or incomplete command    | Shown as plain text, or dropped without a word      | Error box with the source and the reason       |
| Label of a text box               | The input's name                                    | The `label` parameter; no label if omitted     |
| Parameters                        | By position only                                    | By position or name (`max=10`), in any order   |
| Slider parameters                 | All five values, in order, none negative            | Only `name`; the rest have defaults            |
| Radio and checkbox labels         | Required, in `"..."`                                | Optional; quotes only when needed              |
| Escapes                           | `\(`, `\)` and `\"` in radio and checkbox labels    | The full set, in every value                   |
| Required slider                   | Always counted as answered                          | Must be moved first                            |
| Unanswered inputs in the output   | Untouched sliders and empty checkbox lists included | Left out                                       |
| Order of the output               | Grouped by input type                               | Document order                                 |
| `save` button with a target       | Target ignored; file named after `title`            | Target is the suggested file name              |
| `submit` button without a target  | Posted to `survey.json`, which failed               | Uses `submitUrl`, or explains that none is set |
| `callback` button without handler | The app crashed                                     | Explains that `onSubmit` is not set            |
| Hidden section inside another     | Not supported                                       | Supported                                      |
| Section linked from two questions | Follows the question answered last                  | Open while any linked option is chosen         |
| Required list naming no input     | Ignored                                             | Warning under the button                       |
| `onSubmit` parameter type         | `Function?`                                         | `void Function(Map<String, dynamic>)?`         |
| SDK                               | Dart 3.4.3 or later                                 | Dart 3.13 and Flutter 3.47, with `material_ui` |

<!-- markdownlint-enable MD013 -->

### Upgrade Checklist

1. Write every command name in the case shown in the
   [Command Index](#command-index).
2. Replace spaces and symbols in input names and hidden ids with `_`, and
   change the matching `hidden=` values and required lists. Give text
   boxes a `label` if they should show text.
3. Replace button types `0`, `1` and `2` with `save`, `submit` and
   `callback`.
4. Rewrite headings and aligned text as one-line commands, e.g.
   `%% H3(Part 1, center)`; quote any text that contains a comma. Close
   each dropdown's options with `%% Dropdown-End`, and change its first
   line to `%% Dropdown-Begin(...)`.
5. Put the file name of every `Image`, `Video` and `Audio` in quotes,
   e.g. `%% Image("clinic.jpg")`.
6. Mark required sliders clearly, as people must now move them.
7. Update any code that reads the output: unanswered inputs are left out,
   and keys follow the names you chose in step 2.

## Extending the Package

The code under `lib/src` is organised by role:

| Folder      | Contents                                              |
|-------------|-------------------------------------------------------|
| `parser/`   | Reads and writes commands, builds pages               |
| `commands/` | One `CommandDefinition` per command, and the registry |
| `logic/`    | Conditions, sections and rules that link inputs       |
| `model/`    | Survey state, configuration and value types           |
| `widgets/`  | Flutter widgets                                       |
| `utils/`    | File access, media lookup and saving answers          |

To add a command, write a `CommandDefinition` with its parameters and a
`render` function, and add it to `commands/registry.dart`. The parser,
argument checks and error boxes need no change. A new kind of input also
needs an `InputType`, given as the definition's `input`, so that conditions
and rules can refer to it before it is rendered. The tests in `test/` show
how to check a command.

The survey state (`model/survey_state.dart`) holds the answers and works out
everything that depends on them when asked. Each record of a repeat has a
survey state of its own, whose `outer` is the state holding it: a name the
record does not have is looked up there, and a change on either side is
passed to the other. The state works out whether a section is open,
which options a dropdown offers and what a rule fills in. A command declares
how widgets relate (by linking a section, adding a rule or giving options a
condition) and never changes another widget itself, so the links hold
however the answers change.

A new widget should size itself with `contentFactorOf` or `contentWidthOf`
from `widgets/content_width.dart`, so that it takes the usual content width
on a page and fills its item in a [row](#row).

Use `CommandDefinition.block` only when the command wraps several lines of
content or a list; anything that fits in its arguments is a one-line
command. The registry then explains a command written in the wrong form,
such as `%% H2-Begin` or a `%% Dropdown` without `-Begin`. Set `parsesBody`
on a block whose body holds commands to run, such as a section or a row;
`%%` lines in any other block's body are never run.
