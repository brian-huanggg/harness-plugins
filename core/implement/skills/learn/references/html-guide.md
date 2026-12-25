# Interactive lesson page

Read this only after the user has agreed to a page.

The page is a polished, visual, interactive lesson that walks the learner through the
idea from start to finish. It is not a quiz or a Q&A form. There is no template: design
the layout, visuals and interactions that suit this topic.

## Brief

Settle this before designing:

- Topic or subskill, and the learner's current level (0-5)
- Their misconceptions, in their own terms
- What they should be able to explain or do after the lesson

## Lesson

- Build a path, not a single widget: the problem the idea solves, how it works step by
  step, then a case the learner can change and explore.
- Let each step be seen and manipulated: animate or draw state changes, and let the
  learner step, rewind and change inputs. Use motion only where it shows a change.
- Spend the most care on the point they got wrong.
- Where it helps, have the learner predict before the page shows a result.

## Depth

A walkthrough of the basics is not enough. Go on to cover, where the topic has them:

- The mechanism underneath, not only the observable rule
- Edge cases, and where the simple model stops being true
- Mistakes people make in real code or real work, each with the fix
- At least one experiment that runs the real thing, when the topic can run in a browser,
  so the learner sees evidence and not only a simulation

Check every claim. Leave out what you cannot confirm, or say it is unconfirmed.

## Visual design

- Draw the look from the subject: its own objects, movements and words.
- Pick a small palette and a clear type scale, with light and dark variants.
- Make one element memorable, usually the main visualisation. Keep the rest quiet.
- Avoid stock page furniture: rows of identical cards, decorative gradients, labels
  that carry no information.
- Use system fonts, and respect reduced-motion settings.
- Finish the details: consistent spacing, a clear hierarchy, highlighted code, diagrams
  drawn for this topic, and visible states on every control.
- Screenshot the page at wide and narrow sizes and fix overlaps and weak spots before
  handing it over.

## Requirements

- One self-contained HTML file with no external scripts, styles, fonts or images, so it
  works offline.
- Works on narrow screens and with a keyboard. Never rely on colour alone to carry
  meaning.
- Do not put answers to questions you still plan to ask anywhere in the file.

## Before handing it over

If tools allow, open the page, try every control, look at the layout, and check the
results against real behaviour. Fix what fails. If you could not test it, say so.

Give the full path, ask the learner to come back and explain what they saw, and end
with one question. Using the page is not a check and never raises a level.
