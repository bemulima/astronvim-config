local M = {}
local api = vim.api
local sessions = {}
local function root()
  return vim.fn.resolve(vim.t.project_root or vim.fn.getcwd())
end

local function live(buf)
  if not buf or not api.nvim_buf_is_valid(buf) then return false end
  local job = vim.b[buf].terminal_job_id
  return job and vim.fn.jobwait({job}, 0)[1] == -1
end

local function windows(buf)
  local split, float
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if api.nvim_win_get_buf(win) == buf then
      if api.nvim_win_get_config(win).relative == "" then split = win else float = win end
    end
  end
  return split, float
end

local function size()
  return { relative = "editor", row = 0, col = 0, width = vim.o.columns,
    height = math.max(1, vim.o.lines - vim.o.cmdheight - 1) }
end

local function hide(win)
  if vim.fn.winnr("$") == 1 and api.nvim_win_get_config(win).relative == "" then
    api.nvim_win_set_buf(win, api.nvim_create_buf(true, false))
  else
    api.nvim_win_hide(win)
  end
end

local function bind(buf, path)
  sessions[path] = buf
  vim.b[buf].dit_codex_root = path
  vim.bo[buf].bufhidden = "hide"
  local function map(key, rhs, desc)
    vim.keymap.set("t", key, rhs, { buffer = buf, silent = true, desc = desc })
  end
  map("<Esc><Esc>", [[<C-\><C-n>]], "Codex: normal mode")
  for _, dir in ipairs({"h","j","k","l"}) do
    map("<C-" .. dir .. ">", [[<C-\><C-n><Cmd>lua require("dit_terminal").move("]] .. dir .. [[")<CR>]],
      "Codex: window " .. dir)
  end
end

function M.move(dir)
  local split, float = windows(api.nvim_get_current_buf())
  if float then
    hide(float)
    if split then api.nvim_set_current_win(split) end
  end
  vim.cmd("wincmd " .. dir)
end

local function show(buf, path)
  if not live(buf) then
    local exe = vim.fn.exepath("codex")
    if exe == "" then vim.notify("Codex CLI not found", vim.log.levels.ERROR); return end
    vim.cmd("botright new")
    buf = api.nvim_get_current_buf()
    if vim.fn.jobstart({exe, "--sandbox", "read-only"}, {term=true, cwd=path}) <= 0 then
      vim.notify("Codex launch failed", vim.log.levels.ERROR)
      return
    end
    bind(buf, path)
  else
    api.nvim_open_win(buf, true, { split = "below", win = -1 })
  end
  return buf
end

function M.toggle(full)
  local path = root()
  local buf = sessions[path]
  local split, float
  if live(buf) then split, float = windows(buf) end
  if float then hide(float) end
  if not full and (split or float) then
    if split then hide(split) end
    return
  end
  if not split then
    buf = show(buf, path)
    if not buf then return end
  else
    api.nvim_set_current_win(split)
  end
  if full and not float then
    api.nvim_open_win(buf, true, vim.tbl_extend("force", size(), {style="minimal", border="none"}))
  end
  vim.cmd("startinsert")
end

function M.setup(prefix)
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if vim.bo[buf].buftype == "terminal" then
      local path = vim.b[buf].dit_codex_root or api.nvim_buf_get_name(buf):match("^term://(.*)//%d+:.*/codex$")
      if path and live(buf) then bind(buf, vim.fn.resolve(path)) end
    end
  end
  api.nvim_create_user_command("InfraCodex", function() M.toggle(false) end, {force=true})
  api.nvim_create_user_command("InfraCodexFull", function() M.toggle(true) end, {force=true})
  if prefix and prefix ~= "f" and vim.fn.maparg("<leader>" .. prefix, "n") == "" then
    for key, name in pairs({[prefix]="InfraCodex", f="InfraCodexFull"}) do
      local lhs = "<leader>" .. prefix .. key
      if vim.fn.maparg(lhs, "n") == "" then
        vim.keymap.set("n", lhs, "<Cmd>" .. name .. "<CR>", {desc=name})
      end
    end
  end
  local group = api.nvim_create_augroup("DitTerminal", {clear=true})
  api.nvim_create_autocmd("VimResized", {group=group, callback=function()
    for _, buf in pairs(sessions) do
      local _, float = windows(buf)
      if float then api.nvim_win_set_config(float, size()) end
    end
  end})
  api.nvim_create_autocmd("DirChanged", {group=group, callback=function()
    vim.schedule(function()
      for path, buf in pairs(sessions) do
        if path ~= root() then
          local split, float = windows(buf)
          if float then hide(float) end
          if split then hide(split) end
        end
      end
    end)
  end})
end
return M
