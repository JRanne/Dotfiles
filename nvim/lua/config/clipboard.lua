-- Clipboard for sessions whose yanks may need to reach another machine:
-- every copy is emitted as OSC 52 (inside tmux this becomes a tmux buffer,
-- rebroadcast to every attached client, local or SSH). Paste prefers the
-- local clipboard (Wayland, or pbpaste on a Mac you sit at) when one is
-- available, so content copied in other apps remains pasteable; without one,
-- paste is an OSC 52 query that tmux (or the terminal) answers.
--
-- Outside tmux, SSH and herdr this does nothing and Neovim picks its own
-- provider (wl-clipboard, xclip, pbcopy).
local platform = require("config.platform")
local M = {}

local function proc_lines(pid, file)
  local ok, lines = pcall(vim.fn.readfile, "/proc/" .. pid .. "/" .. file)
  return ok and lines or {}
end

local function proc_ppid(pid)
  for _, line in ipairs(proc_lines(pid, "status")) do
    local ppid = line:match("^PPid:%s+(%d+)")
    if ppid then
      return tonumber(ppid)
    end
  end
end

-- Walks /proc, so it can only answer on Linux.
local function ancestor_process_named(name)
  if not platform.is_linux then
    return false
  end

  local pid = vim.fn.getpid()

  for _ = 1, 16 do
    local ppid = proc_ppid(pid)
    if not ppid or ppid <= 1 then
      return false
    end

    local comm = proc_lines(ppid, "comm")[1] or ""
    if comm:find(name, 1, true) then
      return true
    end

    pid = ppid
  end

  return false
end

function M.setup()
  local in_tmux = vim.env.TMUX ~= nil
  local in_ssh = platform.is_ssh
  local in_herdr = vim.env.HERDR_PANE_ID ~= nil or ancestor_process_named("herdr")

  if not (in_tmux or in_ssh or in_herdr) then
    return
  end

  local osc52 = require("vim.ui.clipboard.osc52")

  -- Commands for the clipboard of the machine Neovim runs on, if it has one
  -- that the user can see.
  local copy_cmd, paste_cmd, primary_flag
  if platform.is_wayland and platform.has("wl-copy") and platform.has("wl-paste") then
    copy_cmd = { "wl-copy", "--sensitive", "--type", "text/plain" }
    paste_cmd = { "wl-paste", "--no-newline" }
    primary_flag = "--primary"
  elseif platform.is_mac and not in_ssh and platform.has("pbcopy") then
    copy_cmd = { "pbcopy" }
    paste_cmd = { "pbpaste" }
  end

  local function with_register(cmd, register)
    cmd = vim.deepcopy(cmd)
    if register == "*" and primary_flag then
      cmd[#cmd + 1] = primary_flag
    end
    return cmd
  end

  local function copy(register)
    local emit = osc52.copy(register)

    return function(lines)
      if copy_cmd then
        vim.fn.system(with_register(copy_cmd, register), lines)
      end

      if vim.g.omarchy_remote_clipboard_osc52 ~= false then
        emit(lines)
      end
    end
  end

  local function paste(register)
    if not paste_cmd then
      return osc52.paste(register)
    end

    return function()
      local lines = vim.fn.systemlist(with_register(paste_cmd, register), "", 1)
      return vim.v.shell_error == 0 and lines or {}
    end
  end

  vim.g.clipboard = {
    name = "RemoteClipboard",
    copy = { ["+"] = copy("+"), ["*"] = copy("*") },
    paste = { ["+"] = paste("+"), ["*"] = paste("*") },
    cache_enabled = 0,
  }
end

return M
