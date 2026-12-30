# Interactive Prompt not capable to handle newline

- STATUS: CLOSED
- PRIORITY: 100
- TAGS: fixme,IP

entering a newline in the IP makes it crash, unable to handle newline.

It only happen when text is pasted into the prompt, otherwise newline <Enter> executes the buffer's text

---

Fix: substitute \r\n for \n and \n for " "
