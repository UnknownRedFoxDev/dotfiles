# Add ability to rename buffers

- STATUS: CLOSED
- PRIORITY: 100
- TAGS: keybind,buffer,cmd,feature

In the world where we have terminal buffers that delete themselves by name, we should be able to retain buffers we want to keep by renaming buffers.
This is useful as we now associated to terminal buffer their command ran and cwd (see TASK(20261229-211559))

---

Change: + Added <A-B> to RenameBuffer
        + RenameBuffer checks if new name doesn't already exist for another buffer. If it does, it allows the user to kill the old buffer.
        + Running last command on a buffer with a different name from *Run Output* will retain the name it has.
