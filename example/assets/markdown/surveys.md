%% Menu-Begin
- Choices
- Sliders
- Text
- Media
- Layout
- New Syntax
- Logic
- Retired Syntax
%% Menu-End

## Choices

%% Description-Begin
This survey shows the **selection widgets**: a date picker, a dropdown menu,
radio buttons and checkboxes, and follow-up questions that appear only when a
particular option is chosen.
%% Description-End

%% EmptyLine

1. When did you last visit the campus? (Required for saving)

%% Calendar(last_visit, label=Date of last visit)

%% EmptyLine

2. Which building did you visit? (Required for saving)

%% Dropdown-Begin(building, label=Building)
- Hancock Library
- Birch Building
- Chifley Library
- Somewhere else
%% Dropdown-End

%% EmptyLine

3. How did you travel to campus? Only one option can be chosen. (Required)

%% Radio(travel, walk, Walk)

%% Radio(travel, bike, Bike)

%% Radio(travel, bus, Bus or light rail)

%% Radio(travel, car, Car, hidden=car_details)

%% Radio(travel, other, "Something else. This is a long label that wraps
onto the next line if it needs to. When it wraps, it stays aligned with the
first line. It contains commas, so it is written in quotes.",
hidden=travel_other)

%% Hidden-Begin(car_details)
You chose **Car**, so this follow-up question appears.
%% InputSL(car_park, label=Where did you park?)
%% Hidden-End

%% Hidden-Begin(travel_other)
You chose **Something else**, so this follow-up question appears.
%% InputSL(travel_detail, label=How did you travel?)
%% Hidden-End

%% EmptyLine

4. Which facilities did you use? Choose all that apply. (Required for
   submitting)

%% Checkbox(facilities, library, Library)

%% Checkbox(facilities, lab, Computer lab (level 2))

%% Checkbox(facilities, food, Café\, shop or bar)

%% Checkbox(facilities, gym, Gym, hidden=gym_details)

%% Hidden-Begin(gym_details)
You ticked **Gym**, so this follow-up question appears.
%% Slider(gym_visits, 0, 7, step=1)
%% Hidden-End

%% EmptyLine

%% Description-Begin
The **Save** button saves the answers to a JSON file named after the survey.
The **Submit** button sends them to a URL as JSON. Start the test server with
`make server` in the example folder before submitting.

Answers inside a follow-up question that is closed are left out.
%% Description-End

%% EmptyLine

%% Button-Begin(Save, save)
- last_visit
- building
- travel
%% Button-End

%% EmptyLine

%% Button-Begin(Submit, submit, http://127.0.0.1:8081/receive-json)
- travel
- facilities
%% Button-End

%% EmptyLine

## Sliders

%% Description-Begin
This survey shows **sliders**. The author chooses the lowest and highest
values, the starting value and the step. Every value except the name is
optional.
%% Description-End

%% EmptyLine

1. How would you describe your mood right now? (Required)

   This slider runs from 0 to 100, the default range. A required slider must
   be moved before the survey can be saved.

%% H1(😭☹️🙂️😄, justify)

%% Slider(mood)

%% EmptyLine

2. How satisfied are you with us?

   All five values are given by position: the name, lowest 1, highest 5,
   starting at 3, in steps of 1.

%% Align(12345, justify)

%% Slider(satisfaction, 1, 5, 3, 1)

%% EmptyLine

3. How many minutes did you spend outdoors today?

   Named values may be given in any order. Here the highest value is 120 and
   the step is 15; the lowest and starting values take the default of 0.

%% Slider(outdoors, step=15, max=120)

%% EmptyLine

4. What was the temperature this morning, in °C?

   Values may be negative or decimal.

%% Slider(temperature, -10, 40, value=15, step=0.5)

%% EmptyLine

%% Description-Begin
The **Save** button needs the mood slider to be moved. The **Submit** button
has no URL of its own, so it uses the `submitUrl` the app gives the widget.
%% Description-End

%% EmptyLine

%% Button-Begin(Save, save)
- mood
%% Button-End

%% EmptyLine

%% Button(Submit, submit)

%% EmptyLine

## Text

%% Description-Begin
This survey shows the **text tools**: markdown formatting, description boxes,
headings, text alignment, page breaks and text inputs.
%% Description-End

%% EmptyLine

This paragraph uses **markdown** formatting. Click
[here](https://www.markdownguide.org/basic-syntax/) to learn more about
_markdown_.

%% EmptyLine

%% Description-Begin
This is a description box. It also supports **markdown formatting**, including
[links](https://www.markdownguide.org/basic-syntax/).
%% Description-End

%% EmptyLine

Next are headings of each size, and text with each alignment.

%% H1(Heading 1)

%% H2(Heading 2)

%% H3(Heading 3)

%% H4(Heading 4)

%% H5(Heading 5)

%% H6(Heading 6)

%% Align(Left-aligned text, left)

%% Align(Centred text, center)

%% Align(Right-aligned text, right)

%% Align("Justified text, with the words spread evenly across the line.",
justify)

%% PageBreak

%% Description-Begin
The text inputs are on this page. The name of an input is the key of its
answer in the output; the label is the text shown in the box.
%% Description-End

%% EmptyLine

1. What is your name? (Required)

   A single-line input: people can type or paste one line of text.

%% InputSL(full_name, label=Your name)

%% EmptyLine

2. Do you have any feedback or suggestions?

   A multi-line input: people can write several lines.

%% InputML(feedback, label=Your feedback)

%% EmptyLine

%% Description-Begin
The **Show answers** button passes the answers to the app's `onSubmit`
function. This example app shows them in a dialogue.
%% Description-End

%% EmptyLine

%% Button-Begin(Show answers, callback)
- full_name
%% Button-End

%% EmptyLine

## Media

%% Description-Begin
This survey shows the **media tools**: video, audio, images and a countdown
timer. They can add context to questions or give instructions.
%% Description-End

%% EmptyLine

1. A sample video. It could be an instructional video or one related to the
   survey.

%% EmptyLine

%% Video("sample_video.mp4")

%% H6("📍The Birch Building, ANU. Filmed by @tonypioneer.", right)

%% EmptyLine

2. A sample audio clip. It could be a voice message, background music or a
   recording related to the survey.

%% Audio("sample_audio.mp3")

%% EmptyLine

3. A sample image. The *Original* image fills the width of the form and keeps
   its aspect ratio. The *Resized* images are given a width and height; the
   aspect ratio is still kept, so the width follows the height.

%% EmptyLine

%% Align(Original, center)

%% Image("sample_image.jpg")

%% H6("📍Hancock Library, ANU. Photo by @tonypioneer.", right)

%% Align(Resized (400 x 300), center)

%% Image("sample_image.jpg", 400, 300)

%% EmptyLine

%% Align(Resized (133 x 100), center)

%% Image("sample_image.jpg", width=133, height=100)

%% EmptyLine

4. A countdown timer of one and a half minutes.

%% Timer(1m30s)

%% EmptyLine

## Layout

%% Description-Begin
This survey shows how to put several widgets **side by side** with rows,
set the width of each part of a row with cells, and add blank space with
spacers.
%% Description-End

%% EmptyLine

1. **Equal widths.** Each widget in a row takes an equal share of its width.

%% Row-Begin
%% InputSL(given_name, label=Given name)
%% InputSL(family_name, label=Family name)
%% Calendar(birth_date, label=Date of birth)
%% Row-End

%% EmptyLine

2. **Set widths.** A cell sets its width as a percentage of the row, in
   pixels, or `auto` for an equal share of what is left. Here the question
   takes 30%, and the answer the rest.

%% Row-Begin(align=center)
%% Cell-Begin(30%)
How many hours did you sleep last night?
%% Cell-End
%% Cell-Begin(auto)
%% Slider(sleep_last_night, max=12, step=0.5)
%% Cell-End
%% Row-End

%% EmptyLine

3. **Several widgets in one cell.** A cell may hold any number of widgets,
   one above the other, including another row.

%% Row-Begin(gap=32)
%% Cell-Begin(50%)
%% H4(Before work)
%% Radio(breakfast, yes, I had breakfast)
%% Radio(breakfast, no, I skipped breakfast)
%% Cell-End
%% Cell-Begin(50%)
%% H4(After work)
%% Checkbox(evening, walk, A walk)
%% Checkbox(evening, screen, Screen time)
%% Checkbox(evening, read, Reading)
%% Cell-End
%% Row-End

%% EmptyLine

4. **Spacers.** In a row, a spacer is horizontal blank space: a fixed
   width, or flexible to push the widgets on either side of it apart.

%% Row-Begin
%% Cell-Begin(200px)
%% Button(Save, save, layout)
%% Cell-End
%% Spacer
%% Cell-Begin(200px)
%% Button(Show answers, callback)
%% Cell-End
%% Row-End

Outside a row, a spacer is vertical space of any height.

%% Spacer(48px)

%% Align(48 pixels above this line, center)

## New Syntax

%% Description-Begin
This survey shows what version 0.0.14 adds to the command syntax: named and
optional parameters, labels, quotes and escapes, names in any alphabet and
follow-up questions inside follow-up questions.
%% Description-End

%% EmptyLine

1. **Named parameters in any order.** After any positional values, parameters
   may be named and given in any order.

%% Slider(max=10, name=energy, value=5)

%% EmptyLine

2. **Omitted values.** An empty value is left out and takes its default.
   This slider runs from 0 (the default) to 12 in steps of 0.5.

%% Slider(sleep_hours, , 12, , 0.5)

%% EmptyLine

3. **Names and labels.** A name may contain letters from any alphabet, digits,
   `_`, `-` and `.`, but no spaces. Put the text people read in the label.

%% InputSL(café_name, label=Your favourite café (on or off campus))

%% EmptyLine

4. **Quotes and escapes.** Quote a value that contains a comma, or escape the
   comma. Balanced brackets need nothing; a lone bracket is escaped.

%% Checkbox(snacks, nuts, "Nuts, seeds or dried fruit")

%% Checkbox(snacks, fruit, Fruit\, fresh or tinned)

%% Checkbox(snacks, bar, 'A muesli bar (the "healthy" kind)')

%% Checkbox(snacks, other, Something else :\))

%% Checkbox(snacks, none, Nothing\nI skipped snacks today)

%% EmptyLine

5. **Follow-up questions inside follow-up questions.** Choose *Yes*, then
   *With milk*.

   Do you drink coffee?

%% Radio(coffee, yes, Yes, hidden=coffee_more)

%% Radio(coffee, no, No)

%% Hidden-Begin(coffee_more)
How do you take it?

%% Radio(coffee_style, black, Black)

%% Radio(coffee_style, milk, With milk, hidden=milk_kind)

%% Hidden-Begin(milk_kind)
%% Dropdown-Begin(milk, label=Which milk?)
- Dairy
- Oat
- Soy
%% Dropdown-End
%% Hidden-End
%% Hidden-End

%% EmptyLine

6. **Named button types.** Buttons are `save`, `submit` or `callback`. This
   one saves the answers, suggesting the file name `new_syntax.json`.

%% Button(label=Save, type=save, target=new_syntax)

%% EmptyLine

%% Button(Show answers, callback)

%% EmptyLine

## Logic

%% Description-Begin
This survey shows how widgets depend on one another: sections that appear
under a condition, dropdowns whose options follow another answer, and
answers filled in from other answers.
%% Description-End

%% EmptyLine

1. **Conditional sections.** A section between `Show-Begin` and `Show-End`
   appears while its condition holds. Do you have a pet?

%% Radio(pet, yes, Yes)

%% Radio(pet, no, No)

%% Show-Begin(pet == yes)
What kind of pet? Tick all that apply.

%% Checkbox(pet_kind, dog, Dog)

%% Checkbox(pet_kind, cat, Cat)

%% Checkbox(pet_kind, other, Something else)

%% Show-Begin(pet_kind == other)
%% InputSL(pet_other, label=What kind of pet?)
%% Show-End

%% Show-Begin(pet_kind in (dog, cat) and not pet_kind == other)
Dogs and cats only: how many walks or play sessions a day?

%% Slider(pet_play, 0, 6, 1)
%% Show-End
%% Show-End

%% EmptyLine

2. **Conditions on numbers.** Type your age; the next question appears for
   18 or over.

%% InputSL(age, label=Age in years)

%% Show-Begin(age >= 18)
%% Radio(licence, yes, I hold a driving licence)

%% Radio(licence, no, I do not hold a driving licence)
%% Show-End

%% EmptyLine

3. **Cascading dropdowns.** The regions offered follow the country, and the
   cities follow the region. Changing the country clears a region or city
   that no longer fits.

%% Row-Begin
%% Dropdown-Begin(country, label=Country)
- Australia
- New Zealand
%% Dropdown-End
%% Dropdown-Begin(region, label=State or region, parent=country)
Australia:
- New South Wales
- Victoria
- Australian Capital Territory
New Zealand:
- Auckland
- Canterbury
%% Dropdown-End
%% Dropdown-Begin(city, label=City, parent=region)
New South Wales:
- Sydney
- Newcastle
Victoria:
- Melbourne
- Geelong
Australian Capital Territory:
- Canberra
Auckland:
- Auckland
Canterbury:
- Christchurch
%% Dropdown-End
%% Row-End

%% EmptyLine

4. **Filling in answers.** Choosing a plan fills in its price and sessions,
   which you may still change. Your full name is put together from the two
   names above it.

%% Dropdown-Begin(plan, label=Plan)
- Basic
- Standard
- Premium
%% Dropdown-End

%% Row-Begin
%% InputSL(price, label=Price per month)
%% Slider(sessions, 0, 12)
%% Row-End

%% Set(price, $10, plan == Basic)
%% Set(price, $20, plan == Standard)
%% Set(price, $35, plan == Premium)
%% Set(sessions, 4, plan == Basic)
%% Set(sessions, 8, plan == Standard)
%% Set(sessions, 12, plan == Premium)

%% Row-Begin
%% InputSL(given_name, label=Given name)
%% InputSL(family_name, label=Family name)
%% Row-End

%% InputSL(full_name, label=Full name)

%% Set(full_name, {given_name} {family_name})

%% EmptyLine

%% Button-Begin(Show answers, callback)
- pet
- pet_other
- country
- region
- city
%% Button-End

## Retired Syntax

%% Description-Begin
Each command on this page is written in a form that worked before version
0.0.14 and is no longer accepted. Instead of a widget, each shows a red box
with its source and the reason. The line under each box gives the form to use
now.
%% Description-End

%% EmptyLine

1. Command names are case-sensitive.

%% inputsl(name)

Now: \%% InputSL(name)

%% EmptyLine

2. Input names may not contain spaces. Put readable text in the label.

%% InputSL(Your Name)

Now: \%% InputSL(your_name, label=Your Name)

%% EmptyLine

3. Hidden section ids may not contain spaces either.

%% Radio(pet, dog, Dog, Hidden 1)

%% Hidden-Begin(Hidden 1)
What is your dog's name?
%% Hidden-End

Now: \%% Radio(pet, dog, Dog, hidden_1) and \%% Hidden-Begin(hidden_1)

%% EmptyLine

4. Button types are words, not numbers.

%% Button(Save, 0)

Now: \%% Button(Save, save). Use submit for 1 and callback for 2.

%% EmptyLine

5. A timer needs a time it can read; it no longer counts from zero.

%% Timer(soon)

Now: \%% Timer(5m)

%% EmptyLine

6. Headings and aligned text are one-line commands. The alignment is a
   parameter, not part of the name.

%% H3Center-Begin Part 1 %% H3-End

Now: \%% H3(Part 1, center)

%% EmptyLine

7. Dropdown options go inside a block, like menu items.

%% Dropdown(pet_kind)

Now: \%% Dropdown-Begin(pet_kind), the options as "- option" lines, then
\%% Dropdown-End

%% EmptyLine

8. File names of images, videos and audio go in quotes.

%% Image(sample_image.jpg)

Now: \%% Image("sample_image.jpg")
