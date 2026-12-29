# Make IP scale when there is more text that what can be displayed

- STATUS: CLOSED
- PRIORITY: 100
- TAGS: IP,feature

We know the size of the buffer is X characters. When the text inside it (that we know the size of too) is >X,
scale the IP by +1 height up until there is enough line to display all of the text.

Akin to wrapping text basically.

---

Fix: ceil( (text_width - first_line_width) / window_width ) + 1
