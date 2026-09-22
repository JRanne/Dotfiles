-- Claude Code integration.
--
-- The keymaps below do NOT call `sidekick.cli.send()` directly. send() pastes
-- into the terminal on the very next scheduler tick, so on a cold start the
-- text is swallowed before the Claude TUI can accept input -- Claude draws its
-- input box after ~700ms but only accepts a bracketed paste some seconds
-- later, and no fixed delay or banner marker is reliable. `ask()` instead
-- renders the message while the visual selection is still live, then pastes
-- and *verifies* the paste landed, retrying until it did, and only then
-- submits.

---@param opts { prompt?: string, msg?: string, write?: boolean, close?: boolean }
local function ask(opts)
  local cli = require("sidekick.cli")
  local State = require("sidekick.cli.state")

  -- Render now, while still in visual mode: {selection} resolves from the '<
  -- and '> marks and is gone by the time delivery happens.
  local msg, text = cli.render({ prompt = opts.prompt, msg = opts.msg })
  if not text or msg == "" then
    vim.notify("sidekick: nothing to send (is anything selected?)", vim.log.levels.WARN)
    return
  end

  -- Claude edits the file on disk, so flush the buffer before it reads.
  if opts.write and vim.bo.modified and vim.bo.buftype == "" then
    vim.cmd("silent! write")
  end

  local function claude()
    return State.get({ name = "claude", started = true })[1]
  end

  local function term_body()
    local st = claude()
    local buf = st and st.terminal and st.terminal.buf
    if buf and vim.api.nvim_buf_is_valid(buf) then
      return table.concat(vim.api.nvim_buf_get_lines(buf, -40, -1, false), "\n")
    end
  end

  -- Input box drawn? ("❯" on current builds, "│ >" / the shortcuts hint on others)
  local function has_prompt(body)
    return body ~= nil
      and (body:find("❯", 1, true) or body:match("[│|]%s*>") or body:find("for shortcuts", 1, true)) ~= nil
  end

  -- Paste actually landed? Multi-line pastes collapse to "[Pasted text #N +M lines]".
  local function has_input(body)
    return body ~= nil
      and (body:find("Pasted text", 1, true) or body:match("❯%s+%S") or body:match("[│|]%s*>%s+%S")) ~= nil
  end

  -- Claude is working when it offers "esc to interrupt"; it is waiting on the
  -- user when it asks a question, and then the split must stay open.
  local function is_busy(body)
    return body ~= nil and body:find("to interrupt", 1, true) ~= nil
  end
  local function is_asking(body)
    return body ~= nil and (body:find("Do you want", 1, true) or body:find("1. Yes", 1, true)) ~= nil
  end

  -- Wait for the run to finish, then reload the buffer and hide the split.
  -- The session stays alive, so the next call is warm and delivers instantly.
  local function close_when_done()
    local saw_busy, idle, waited = false, 0, 0
    local t = assert(vim.uv.new_timer())
    t:start(
      1000,
      700,
      vim.schedule_wrap(function()
        waited = waited + 700
        local body = term_body()
        if is_asking(body) then -- needs an answer: leave it open
          t:stop()
          t:close()
          return
        end
        if is_busy(body) then
          saw_busy, idle = true, 0
        else
          idle = idle + 1
        end
        -- two quiet polls after it was working, or a 5 min ceiling
        if (saw_busy and idle >= 2) or waited > 300000 then
          t:stop()
          t:close()
          vim.cmd("silent! checktime")
          cli.hide({ name = "claude" })
        end
      end)
    )
  end

  -- Delivery state machine. Pasting is not fire-and-forget: the terminal
  -- buffer lags the paste by a poll or two, so we wait before deciding a
  -- paste was lost, otherwise it gets pasted twice.
  local phase, attempts, pasted_at = "boot", 0, 0

  -- Press Enter in the Claude TUI.
  --
  -- Not terminal:submit() and not send({submit=true}): both queue "\r" through
  -- nvim_put, i.e. as *pasted* text, and Claude inserts that as a newline in
  -- its prompt instead of submitting. (session:submit() is worse -- it is only
  -- implemented for the tmux/zellij backends and raises on the plain terminal
  -- backend.) A raw channel write is a real keypress.
  local function submit()
    local st = claude()
    local term = st and st.terminal
    if term and term.job and term:is_running() then
      vim.api.nvim_chan_send(term.job, "\r")
    end
  end

  local function try()
    local body = term_body()
    if not has_prompt(body) then
      return false -- still booting
    end

    if phase == "boot" or phase == "paste" then
      if attempts >= 5 then
        vim.notify("sidekick: pasted into Claude but could not confirm; press Enter", vim.log.levels.WARN)
        return true
      end
      attempts = attempts + 1
      cli.send({ name = "claude", text = text, submit = false })
      pasted_at, phase = vim.uv.now(), "verify"
      return false
    end

    if phase == "verify" then
      if has_input(body) then
        submit()
        if opts.close then
          close_when_done()
        end
        return true
      end
      if vim.uv.now() - pasted_at > 3000 then
        phase = "paste" -- lost; paste again
      end
      return false
    end

    return false
  end

  cli.show({ name = "claude", focus = false })
  local timer = assert(vim.uv.new_timer())
  local elapsed = 0
  timer:start(
    400,
    700,
    vim.schedule_wrap(function()
      elapsed = elapsed + 700
      if try() or elapsed > 45000 then
        timer:stop()
        timer:close()
      end
    end)
  )
end

return {
  {
    "folke/sidekick.nvim",
    opts = {
      -- Next Edit Suggestions need copilot-lsp; this config only has
      -- github/copilot.vim (disabled at startup), so keep nes off.
      nes = { enabled = false },
      cli = {
        win = { layout = "right", split = { width = 90 } },
        prompts = {
          grammar = "Fix grammar, spelling and awkward phrasing in this passage from {file}. "
            .. "Edit the file in place with the Edit tool. Preserve meaning, citations and all "
            .. "LaTeX markup (\\cite, \\ref, math, environments). Do not restructure the argument. "
            .. "Reply with a one-line summary only.\n\n{selection}",
          academic = "Tighten this passage from {file} for an IS venue (ICIS/ECIS/HICSS/MISQ): "
            .. "concise, formal, active voice where it reads naturally. Edit the file in place "
            .. "with the Edit tool and keep all LaTeX markup intact. "
            .. "Reply with a one-line summary only.\n\n{selection}",
        },
      },
    },
    config = function(_, opts)
      require("sidekick").setup(opts)

      -- Claude edits files on disk, so buffers have to follow along.
      vim.opt.autoread = true
      vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold", "TermLeave" }, {
        group = vim.api.nvim_create_augroup("sidekick_checktime", { clear = true }),
        callback = function()
          if vim.bo.buftype == "" then
            vim.cmd("silent! checktime")
          end
        end,
        desc = "Reload buffers edited by Claude Code",
      })
    end,
    keys = {
      {
        "<leader>ag",
        function()
          ask({ prompt = "grammar", write = true, close = true })
        end,
        mode = "x",
        desc = "Claude: fix grammar in selection",
      },
      {
        "<leader>aw",
        function()
          ask({ prompt = "academic", write = true, close = true })
        end,
        mode = "x",
        desc = "Claude: academic polish on selection",
      },
      {
        "<leader>av",
        function()
          ask({ msg = "{selection}" })
        end,
        mode = "x",
        desc = "Claude: send selection as context",
      },
      {
        "<leader>ap",
        function()
          require("sidekick.cli").prompt()
        end,
        mode = { "n", "x" },
        desc = "Claude: pick prompt",
      },
      {
        "<leader>ac",
        function()
          require("sidekick.cli").toggle({ name = "claude", focus = true })
        end,
        mode = { "n", "x" },
        desc = "Claude: toggle terminal",
      },
    },
  },
}
