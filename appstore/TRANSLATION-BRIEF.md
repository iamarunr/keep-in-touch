# Translating Been a While

Been a While is an iPhone, iPad, Mac and Apple Watch app for staying in touch with people a few
at a time. You choose people from your contacts and put each in a group (Family, Close friends,
Colleagues, Other). Each group has a pace, such as every 2 months. When that much time has passed
since you were last in touch with someone, they "come up" on a short daily list called Today. You
tap Message or Call, then "I got in touch". "Later" moves a person off today's list for a week.
Each person has a ring that is full right after contact and empties as time passes.

## Voice

Calm, warm, plain. A thoughtful friend, not a productivity tool. Never guilt: nothing like
"overdue", "missed", "late", "streak", "score". Short sentences. No exclamation marks unless the
English has one. No marketing language in the app's own text.

Write the way Apple's own apps are written in your language. Use the form of address Apple uses
in that language's iOS (German: du. French: vous. Spanish: tú. Italian: tu. Brazilian Portuguese:
você. Japanese: です/ます, no pronoun. Korean: 해요체. Simplified Chinese: 你. Hindi: आप).

## Fixed terms

- "Been a While" is the app's name. Never translate or transliterate it.
- Use Apple's official terms in your language for: Settings, Contacts, Messages, Phone, Mail,
  Home Screen, Lock Screen, widget, iCloud, Siri, Shortcuts, Apple Watch, iPhone, iPad, Mac,
  notifications, and for the standard buttons Cancel, Done, Edit, Save, Back, Close, Search, Undo,
  Remove, Add, Continue. WhatsApp and iCloud stay as they are.
- Choose one translation for each of these and use it everywhere:
  - "in touch" / "I got in touch" (a button: the user says they have contacted this person, by any
    means: a call, a message, a visit). First person, past.
  - "Last in touch" (label before a time or date)
  - "Later" (a button: not today, show me this person again in a week)
  - "Today" (the title of the daily list)
  - "People" (the list of everyone you added)
  - "group", and the four group names
  - "comes up" (appears on today's list)
  - "pace" / "how often"
  - "ring"
  - "reminder" (one notification a day)
  - "backup"

## Rules

1. Each entry is a whole phrase. Translate the meaning; reorder freely.
2. Keep every placeholder: `%@` (text), `%lld` (a number), `${applicationName}`, `${person}`.
   The translation must contain exactly the same placeholders as the English. If you change
   their order and there are two or more, number them: `%1$@`, `%2$lld`.
3. A person's name is never put inside a sentence by the app, so you never need to inflect a name.
4. `where` shows the line of code the text comes from. Use it to tell a button from a title from
   a sentence, and what a `%@` will hold. When `%@` holds a count of people, it is filled with
   the translation of "1 person" or "%lld people" in its plain (dictionary) form, so word the
   sentence so that form fits.
5. The eight "about …" entries ("about a week", "about %lld months") are only ever used to fill
   the `%@` in these four: "The next reminder is in %@.", "If so, the next reminder is in %@.",
   "Saved. The next reminder is in %@.", "Next reminder in %@". Make the two halves fit together
   grammatically (case, particles, word order).
6. The "Every …" entries ("Every week", "Every %lld months") stand alone as a label: how often a
   person comes up. Capitalise as a label would be in your language.
7. Short things must stay short: buttons, tab names, row labels, widget and Watch text (anything
   whose `where` is in Widgets/, Watch/, WatchFace/ or WatchCommon/). Aim for no more than about
   30% longer than the English; shorter is fine.
8. Entries with `"translate": false` are copied unchanged.
9. Entries with `"plural": true` contain one `%lld`. Give them as an object with the plural
   categories your language needs for whole numbers: `{"one": "…", "other": "…"}` for German,
   Spanish, French, Italian, Brazilian Portuguese and Hindi; a plain string for Japanese, Korean
   and Chinese. Keep `%lld` in every form.
10. Keep " · " (a middle dot with spaces) where the English has it, and "…" as one character.
11. Use Western digits (0-9). Do not add or remove full stops compared with the English, except
    where your language's punctuation differs (for example 。 in Japanese and Chinese).
12. The three App Shortcuts phrases (table "AppShortcuts") are what a person says to Siri. They
    must sound natural when spoken and must contain `${applicationName}`.

## The App Store text

`store-en.json` holds the App Store page: each entry has `text`, a `limit` in characters, and
sometimes a `note`. Here a warmer, more inviting voice is right, but stay honest: do not add
claims, features or superlatives that are not in the English. Respect every limit. In the
description keep the section headings in capitals where your script has capitals, and keep the
"•" bullets and blank lines.

