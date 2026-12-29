--- The conversation, over one of three routes:
---   claude: the Claude Code installed here, with its own login. Uses the plan limits.
---   codex:  the Codex CLI installed here, also with its own login.
---   api:    the Claude API over curl, since there is no official SDK for Lua. Uses API credits.
local lang, settings = require('yandevim.lang'), require('yandevim.settings')
local M = { url = 'https://api.anthropic.com/v1/messages', history = {} }
M.NAMES = { claude = 'Claude Code', codex = 'Codex', api = 'Claude API' }

--- Finds the credential and calls cb(header line | nil). It is never written to disk and never shows up in the process list.
function M.credential(cb)
  local env = vim.env
  if (env.ANTHROPIC_API_KEY or '') ~= '' then return cb('x-api-key: ' .. env.ANTHROPIC_API_KEY) end
  if (env.ANTHROPIC_AUTH_TOKEN or '') ~= '' then return cb('Authorization: Bearer ' .. env.ANTHROPIC_AUTH_TOKEN) end
  if vim.fn.executable('ant') == 0 then return cb(nil) end
  -- The login made by `ant auth login`. Another program called ant fails here, and that is fine.
  vim.system({ 'ant', 'auth', 'print-credentials', '--access-token' }, { text = true, timeout = 10000 }, vim.schedule_wrap(function(r)
    local token = vim.trim(r.stdout or '')
    cb(r.code == 0 and token:match('^%S+$') and 'Authorization: Bearer ' .. token or nil)
  end))
end

--- Who she is. The numbers are from the start of the conversation: the text cannot change halfway through it.
function M.persona(o, m, rivals)
  local words = lang.words(lang.speech)
  local names = vim.tbl_map(function(r) return r.name end, rivals)
  local parts = vim.list_slice(words.persona)
  parts[1] = parts[1]:format(o.name)
  parts[#parts + 1] = words.facts:format(lang.her(m.mood), m.streak, m.today, m.week, m.away, #names > 0 and table.concat(names, ', ') or words.none, m.course or 0, m.fresh and words.first or '')
  return table.concat(parts, '\n\n')
end

--- A quoted value in a curl config file.
local function quoted(s) return '"' .. s:gsub('\\', '\\\\'):gsub('"', '\\"'):gsub('\n', '\\n'):gsub('\r', '\\r'):gsub('\t', '\\t') .. '"' end

--- Builds the answer blocks from the events and reports every new piece of text.
function M.reader(on_text)
  local l = { blocks = {}, rest = '' }
  local function event(e)
    if e.type == 'stream_event' then e = e.event end -- Claude Code wraps the API events
    -- The Codex events. The answer comes in one piece.
    if e.type == 'thread.started' then l.conversation = e.thread_id
    elseif e.type == 'item.completed' and e.item and e.item.type == 'agent_message' then l.blocks = { { type = 'text', text = e.item.text } }; on_text(l.text())
    elseif e.type == 'turn.failed' then l.err = e.error and e.error.message or 'error' end
    if e.type == 'message_start' then l.blocks = {}
    elseif e.type == 'result' then l.err = e.is_error and (e.result or e.subtype or 'error') or nil
    elseif e.type == 'content_block_start' then l.blocks[e.index + 1] = e.content_block
    elseif e.type == 'content_block_delta' then
      local b, d = l.blocks[e.index + 1], e.delta
      if not b then return end
      if d.type == 'text_delta' then b.text = (b.text or '') .. d.text; on_text(l.text())
      elseif d.type == 'thinking_delta' then b.thinking = (b.thinking or '') .. d.thinking
      elseif d.type == 'signature_delta' then b.signature = (b.signature or '') .. d.signature end
    elseif e.type == 'message_delta' then l.finish = e.delta.stop_reason or l.finish
    elseif e.type == 'error' then l.err = e.error and e.error.message or 'error' end
  end
  function l.text()
    local t = {}
    for _, b in ipairs(l.blocks) do if b.type == 'text' then t[#t + 1] = b.text end end
    return vim.trim(table.concat(t))
  end
  --- The chunks are cut anywhere, even in the middle of an accented letter: only whole lines are read.
  function l.read(chunk)
    l.rest = l.rest .. chunk
    while true do
      local line, rest = l.rest:match('^([^\n]*)\n(.*)$')
      if not line then break end
      l.rest = rest
      local data = line:match('^data: ?(.*)$') or line:match('^{.*}$')
      local ok, e = pcall(vim.json.decode, data or '', { luanil = { object = true, array = true } })
      if data and ok and type(e) == 'table' then event(e) end
      if not data and line ~= '' and not line:match('^event:') then l.stray = (l.stray or '') .. line end
    end
  end
  return l
end

--- Runs a command that answers in events and calls finish(reader | nil, err).
local function run(command, input, cwd, on_text, finish)
  local l = M.reader(on_text)
  local ok, err = pcall(vim.system, command, {
    stdin = input, cwd = cwd,
    stdout = vim.schedule_wrap(function(_, p) if p then l.read(p) end end),
  }, function(r)
    -- Two turns of the loop, to run after the last chunks of stdout.
    vim.schedule(function() vim.schedule(function()
      if l.rest ~= '' then l.read('\n') end
      local failure = l.err or r.code ~= 0 and vim.trim((l.stray or '') .. ' ' .. (r.stderr or ''))
      if failure then return finish(nil, failure) end
      if l.finish == 'refusal' or l.text() == '' then return finish(nil, 'no answer') end
      finish(l)
    end) end)
  end)
  if not ok then finish(nil, tostring(err)) end
end

local function uuid()
  local b = { vim.uv.random(16):byte(1, 16) }
  b[7], b[9] = b[7] % 16 + 64, b[9] % 64 + 128
  return ('%02x%02x%02x%02x-%02x%02x-%02x%02x-%02x%02x-%02x%02x%02x%02x%02x%02x'):format(unpack(b))
end

--- Through Claude Code: no tools and none of the user's settings (--safe-mode). Just talk.
local function via_claude(o, system, text, on_text, finish)
  local folder = vim.fs.joinpath(vim.fn.stdpath('cache'), 'conversation')
  vim.fn.mkdir(folder, 'p')
  M.session = M.session or uuid()
  -- With a key in the environment, Claude Code would bill the key and not the plan.
  local command = { 'env', '-u', 'ANTHROPIC_API_KEY', '-u', 'ANTHROPIC_AUTH_TOKEN', 'claude', '-p', '--safe-mode',
    '--tools', '', '--strict-mcp-config', '--disable-slash-commands', '--system-prompt', system, '--model', o.model, '--effort', o.effort or 'low',
    '--output-format', 'stream-json', '--verbose', '--include-partial-messages', M.started and '--resume' or '--session-id', M.session }
  run(command, text, folder, on_text, function(l, err)
    if l then M.started = true
    elseif not M.started then M.session = nil end
    if not l and err:lower():find('logged in') then err = 'no credential' end
    finish(l and l.text(), err)
  end)
end

--- Through Codex: read-only, no shell, no search and none of the user's settings. Just talk.
local function via_codex(o, system, text, on_text, finish)
  local folder = vim.fs.joinpath(vim.fn.stdpath('cache'), 'conversation')
  vim.fn.mkdir(folder, 'p')
  local command = { 'codex', 'exec', '--json', '--skip-git-repo-check', '--ignore-user-config', '--ignore-rules', '--sandbox', 'read-only',
    '-c', 'features.shell_tool=false', '-c', 'web_search="disabled"', '-c', 'project_doc_max_bytes=0',
    '-c', ('model_reasoning_effort="%s"'):format(o.effort or 'low'), '-c', 'developer_instructions=' .. vim.json.encode(system) }
  if o.codex_model then vim.list_extend(command, { '--model', o.codex_model }) end
  if M.conversation then vim.list_extend(command, { 'resume', M.conversation }) end
  command[#command + 1] = '-'
  run(command, text, folder, on_text, function(l, err)
    if l then M.conversation = l.conversation or M.conversation end
    local e = (err or ''):lower()
    if e:find('not logged in') or e:find('codex login') or e:find('401') then err = 'no credential' end
    finish(l and l.text(), err)
  end)
end

--- The chat programs installed here.
function M.installed() return vim.tbl_filter(function(p) return vim.fn.executable(p) == 1 end, { 'claude', 'codex' }) end

--- What the user picked on the homepage, or nil.
function M.chosen()
  local provider = settings.read().provider
  return M.NAMES[provider] and provider or nil
end
--- Saves the choice and starts another conversation.
function M.choose(provider)
  settings.save({ provider = provider })
  M.restart()
end
--- Forgets the conversation so far.
function M.restart()
  M.session, M.started, M.conversation, M.history = nil, nil, nil, {}
end

--- The route in use: the one in the config, the one picked on the homepage or whatever is installed.
function M.provider(o)
  return M.NAMES[o.provider] and o.provider or M.chosen() or M.installed()[1] or 'api'
end

--- Sends `text`, calls on_text(partial) while the answer arrives and on_end(text | nil, err) at the end.
function M.send(o, system, text, on_text, on_end)
  if M.busy then return end
  M.busy = true
  local function finish(...) M.busy = false; on_end(...) end
  local provider = M.provider(o)
  if provider == 'claude' then return via_claude(o, system, text, on_text, finish) elseif provider == 'codex' then return via_codex(o, system, text, on_text, finish) end
  M.credential(function(header)
    if not header then return finish(nil, 'no credential') end
    local messages = vim.list_extend(vim.list_slice(M.history), { { role = 'user', content = text } })
    local body = vim.json.encode({
      model = o.model, max_tokens = 16000, stream = true, system = system, messages = messages,
      output_config = { effort = o.effort or 'low' }, cache_control = { type = 'ephemeral' },
      -- If the model refuses by mistake, the API tries another one in the same call. Haiku does not accept this.
      fallbacks = not o.model:find('haiku') and 'default' or nil,
    })
    local config = { 'url = ' .. quoted(M.url), 'header = ' .. quoted(header), 'header = "content-type: application/json"', 'header = "anthropic-version: 2026-10-21"' }
    if not o.model:find('haiku') then config[#config + 1] = 'header = "anthropic-beta: server-side-fallback-2026-07-01"' end
    config[#config + 1] = 'data-raw = ' .. quoted(body)
    -- The config goes through stdin, so the key does not show up in `ps`.
    run({ 'curl', '-sS', '-N', '--fail-with-body', '--connect-timeout', '10', '--max-time', '120', '--config', '-' }, table.concat(config, '\n') .. '\n', nil, on_text, function(l, err)
      if not l then return finish(nil, err) end
      M.history = messages
      M.history[#M.history + 1] = { role = 'assistant', content = l.blocks }
      finish(l.text())
    end)
  end)
end

return M
