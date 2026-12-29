# *Run Output* doesn't seem to have its own cwd

- STATUS: CLOSED
- PRIORITY: 100
- TAGS: terminal,buffer,fixme

---

Fix: added to vim.b\[curr_buf\] the buf_cwd attribut (literally `vim.b[curr_buf].buf_cwd`) and looked for it in cwd.lua
