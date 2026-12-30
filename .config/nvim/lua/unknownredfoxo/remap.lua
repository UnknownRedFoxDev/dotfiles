vim.keymap.set("n", "<leader>fe", vim.cmd.Dired)
vim.keymap.set("n", "<leader>w", vim.cmd.w)
vim.keymap.set("n", "<leader>q", vim.cmd.q)
vim.keymap.set("n", "<Esc>", vim.cmd.nohlsearch)
vim.keymap.set("n", "<C-c>", vim.cmd.nohlsearch)
vim.keymap.set("n", "<leader>u", vim.cmd.UndotreeToggle)
vim.keymap.set("n", "<leader>gg", "<cmd>Neogit<cr>", { desc = "Open Neogit UI" })

vim.keymap.set("n", "<A-p>", function()
    require("telescope.builtin").git_files()
end)

vim.keymap.set("v", "<Leader>a", ":'<,'>AlignRegex<CR>", { silent = true })
vim.keymap.set("v", "<A-j>", ":m '>+1<CR>gv=gv", { noremap = true, silent = true })
vim.keymap.set("v", "<A-k>", ":m '<-2<CR>gv=gv", { noremap = true, silent = true })
vim.keymap.set("n", "<A-j>", ":m .+1<CR>", { noremap = true, silent = true })
vim.keymap.set("n", "<A-k>", ":m .-2<CR>", { noremap = true, silent = true })
vim.keymap.set("n", "<C-K>", function()
    local line = vim.api.nvim_get_current_line()
    local row = vim.api.nvim_win_get_cursor(0)[1]
    vim.api.nvim_buf_set_lines(0, row, row, false, { line })
    vim.api.nvim_win_set_cursor(0, { row, 0 })
end, { noremap = true, silent = true })

vim.keymap.set("n", "<C-J>", function()
  local line = vim.api.nvim_get_current_line()
  local row = vim.api.nvim_win_get_cursor(0)[1]
  vim.api.nvim_buf_set_lines(0, row - 1, row - 1, false, { line })
  vim.api.nvim_win_set_cursor(0, { row + 1, 0 })
end, { noremap = true, silent = true })

local ip = require("unknownredfoxo.interactive_prompt")
vim.keymap.set("n", "<Leader>ff", ip.select_file, { desc = "Find file" })
vim.keymap.set("n", "<A-b>", ip.select_buffer, { desc = "Find buffer" })
vim.keymap.set("n", "<A-x>", ip.select_executable, { desc = "Run Executable" })
vim.keymap.set("n", "<A-m>", ip.man_page, { desc = "Find man page" })

local utils = require("unknownredfoxo.utils")
vim.keymap.set("n", "<C-s>", utils.buffers.displayScratch)
vim.keymap.set('n', '<A-w>', utils.buffers.switchSplitToMain)
vim.keymap.set("n", "<A-B>", utils.buffers.renameBuffer)

vim.keymap.set("n", "<leader>fs", utils.search.grepByCwd)
vim.keymap.set('n', '<A-J>', utils.search.openFileUnderCursor, { silent = true, noremap = true })
vim.keymap.set('n', '<A-e>', utils.search.findFirstError)

vim.keymap.set('n', '<A-t>c', utils.tasks.newTask)
vim.keymap.set("n", "<A-t>f", utils.tasks.findTaskByHUID)
vim.keymap.set('n', '<A-t>F', utils.tasks.createTaskFromComment)

vim.keymap.set("n", "<A-X>", utils.commands.runLastCommandRan)
