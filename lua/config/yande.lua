-- How Yandevim behaves.
return {
  name = 'Yandevim',
  -- 'en', 'pt' or 'auto': what you picked on the homepage (key l) or the language of the system.
  -- `language` is for menus, keymaps and notices. `speech` is for what she says, the course and the practice.
  language = 'auto',
  speech = 'auto',
  -- Which Yandevim: 'redhead', 'neighbor', 'goth' or 'auto', which is the one you picked on the homepage (key y).
  girl = 'auto',
  -- The colors: 'redhead', 'neighbor', 'goth', 'modus' or 'auto', which is what you picked (key y, or :Theme). Any girl goes with any theme.
  theme = 'auto',
  -- Use the background of the terminal, for terminals that are transparent.
  transparent = false,
  -- How she is drawn: 'image', smooth, needs Ghostty or kitty. 'text' uses colored characters and works anywhere. 'auto' looks at the terminal.
  drawing = 'auto',
  -- The characters of the 'text' drawing: 'octants' has more detail and needs Ghostty, kitty or foot. 'quadrants' works anywhere.
  blocks = 'auto',
  -- Who speaks for her:
  --   'claude' uses the Claude Code installed here, with your login and your plan limits
  --   'codex'  uses the Codex installed here, with your login
  --   'api'    uses Claude API credits
  --   'auto'   uses what you picked on the homepage (key i) or whatever is installed
  provider = 'auto',
  -- The Claude model that speaks for her. claude-haiku-5-5 uses a lot less.
  model = 'claude-opus-5-6',
  -- The Codex model. Empty means its own default.
  codex_model = nil,
  -- With false, she only uses the AI when you start talking. On opening, the canned lines are used.
  greet = true,
  -- When you ask from inside a file, send the 40 lines before and after the cursor.
  -- Files such as .env and keys are never sent.
  send_code = true,
  -- Blink, breathe and move her mouth.
  animate = true,
  -- Using an arrow key makes her show up with the knife, until you use h, j, k or l. If you insist, the arrows stop working until you
  -- open the editor again. While inserting text they always work. With false, she does not mind them.
  arrows = true,
  -- Notice when another editor is open. She looks at the list of programs every 4 seconds.
  watch = true,
}
