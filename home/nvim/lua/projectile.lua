local M = {}

local data_file = vim.fn.stdpath('data') .. '/projectile_projects.json'

local function normalize(path)
  local expanded = vim.fn.fnamemodify(path, ':p')
  local norm = vim.fs.normalize(expanded)
  if #norm > 1 and norm:sub(-1) == '/' then
    norm = norm:sub(1, -2)
  end
  return norm
end

local function load_projects()
  local stat = (vim.uv or vim.loop).fs_stat(data_file)
  if not stat then
    return {}
  end
  local f = io.open(data_file, 'r')
  if not f then
    return {}
  end
  local content = f:read('*a')
  f:close()
  local ok, decoded = pcall(vim.json.decode, content)
  if ok and type(decoded) == 'table' then
    return decoded
  end
  return {}
end

local function save_projects(projects)
  local f = assert(io.open(data_file, 'w'))
  f:write(vim.json.encode(projects))
  f:close()
end

local function fuzzy_picker(opts)
  local items = opts.items or {}
  if #items == 0 then
    vim.notify('No saved projects. Use :ProjectileAdd first.', vim.log.levels.INFO)
    return
  end

  local width = math.min(80, math.floor(vim.o.columns * 0.7))
  local list_height = math.min(12, math.max(5, #items))
  local row = math.floor((vim.o.lines - (list_height + 4)) / 2)
  local col = math.floor((vim.o.columns - width) / 2)

  local input_buf = vim.api.nvim_create_buf(false, true)
  local list_buf = vim.api.nvim_create_buf(false, true)

  local input_win = vim.api.nvim_open_win(input_buf, true, {
    relative = 'editor',
    width = width,
    height = 1,
    row = row,
    col = col,
    style = 'minimal',
    border = 'rounded',
    title = ' ' .. (opts.prompt or 'Projects') .. ' ',
    title_pos = 'center',
  })

  local list_win = vim.api.nvim_open_win(list_buf, false, {
    relative = 'editor',
    width = width,
    height = list_height,
    row = row + 3,
    col = col,
    style = 'minimal',
    border = 'rounded',
  })

  vim.api.nvim_set_option_value('cursorline', true, { win = list_win })
  vim.api.nvim_set_option_value('modifiable', false, { buf = list_buf })

  local filtered = vim.deepcopy(items)
  local selected_idx = 1

  local function render()
    vim.api.nvim_set_option_value('modifiable', true, { buf = list_buf })
    vim.api.nvim_buf_set_lines(list_buf, 0, -1, false, filtered)
    vim.api.nvim_set_option_value('modifiable', false, { buf = list_buf })

    if #filtered > 0 then
      selected_idx = math.max(1, math.min(selected_idx, #filtered))
      vim.api.nvim_win_set_cursor(list_win, { selected_idx, 0 })
    end
  end

  local function close()
    vim.cmd('stopinsert')
    if vim.api.nvim_win_is_valid(input_win) then
      vim.api.nvim_win_close(input_win, true)
    end
    if vim.api.nvim_win_is_valid(list_win) then
      vim.api.nvim_win_close(list_win, true)
    end
  end

  local function update_filter()
    local query = vim.api.nvim_buf_get_lines(input_buf, 0, 1, false)[1] or ''
    if query == '' then
      filtered = vim.deepcopy(items)
    else
      filtered = vim.fn.matchfuzzy(items, query)
    end
    selected_idx = 1
    render()
  end

  vim.api.nvim_create_autocmd({ 'TextChangedI', 'TextChanged' }, {
    buffer = input_buf,
    callback = update_filter,
  })

  local function map(mode, lhs, rhs)
    vim.keymap.set(mode, lhs, rhs, { buffer = input_buf, nowait = true, silent = true })
  end

  for _, mode in ipairs({ 'i', 'n' }) do
    map(mode, '<C-n>', function()
      if #filtered > 0 then
        selected_idx = (selected_idx % #filtered) + 1
        render()
      end
    end)
    map(mode, '<Down>', function()
      if #filtered > 0 then
        selected_idx = (selected_idx % #filtered) + 1
        render()
      end
    end)
    map(mode, '<C-p>', function()
      if #filtered > 0 then
        selected_idx = ((selected_idx - 2) % #filtered) + 1
        render()
      end
    end)
    map(mode, '<Up>', function()
      if #filtered > 0 then
        selected_idx = ((selected_idx - 2) % #filtered) + 1
        render()
      end
    end)
    map(mode, '<CR>', function()
      local choice = filtered[selected_idx]
      close()
      if choice and opts.on_select then
        opts.on_select(choice)
      end
    end)
    map(mode, '<Esc>', close)
    map(mode, '<C-c>', close)
  end

  render()
  vim.cmd('startinsert')
end

local uv = vim.uv or vim.loop

local function list_subdirs(dir)
  local dirs = {}
  local handle = uv.fs_scandir(dir)
  if handle then
    while true do
      local name, typ = uv.fs_scandir_next(handle)
      if not name then
        break
      end
      if typ == 'directory' or (typ == 'link' and vim.fn.isdirectory(dir .. '/' .. name) == 1) then
        table.insert(dirs, name)
      end
    end
  end
  table.sort(dirs)
  return dirs
end

local function dir_picker(start_dir, on_select)
  local current_dir = normalize(start_dir or vim.fn.getcwd())
  local subdirs = list_subdirs(current_dir)
  local SELECT_CURR = '.  [Select current directory]'
  local PARENT_DIR = '.. [Parent directory]'

  local width = math.min(80, math.floor(vim.o.columns * 0.7))
  local list_height = 14
  local row = math.floor((vim.o.lines - (list_height + 4)) / 2)
  local col = math.floor((vim.o.columns - width) / 2)

  local input_buf = vim.api.nvim_create_buf(false, true)
  local list_buf = vim.api.nvim_create_buf(false, true)

  local function format_title(dir)
    local max_len = width - 16
    local display = #dir > max_len and ('...' .. dir:sub(-(max_len - 3))) or dir
    return ' Add Project: ' .. display .. ' '
  end

  local input_win = vim.api.nvim_open_win(input_buf, true, {
    relative = 'editor',
    width = width,
    height = 1,
    row = row,
    col = col,
    style = 'minimal',
    border = 'rounded',
    title = format_title(current_dir),
    title_pos = 'center',
  })

  local list_win = vim.api.nvim_open_win(list_buf, false, {
    relative = 'editor',
    width = width,
    height = list_height,
    row = row + 3,
    col = col,
    style = 'minimal',
    border = 'rounded',
    footer = ' <CR>/<C-l>: open | <C-h>: up | <C-s>: add | <Esc>: close ',
    footer_pos = 'center',
  })

  vim.api.nvim_set_option_value('cursorline', true, { win = list_win })
  vim.api.nvim_set_option_value('modifiable', false, { buf = list_buf })

  local filtered = {}
  local selected_idx = 1

  local function render()
    vim.api.nvim_set_option_value('modifiable', true, { buf = list_buf })
    vim.api.nvim_buf_set_lines(list_buf, 0, -1, false, filtered)
    vim.api.nvim_set_option_value('modifiable', false, { buf = list_buf })

    if #filtered > 0 then
      selected_idx = math.max(1, math.min(selected_idx, #filtered))
      vim.api.nvim_win_set_cursor(list_win, { selected_idx, 0 })
    end
  end

  local function update_filter()
    local query = vim.api.nvim_buf_get_lines(input_buf, 0, 1, false)[1] or ''
    if query == '' then
      filtered = { SELECT_CURR }
      if current_dir ~= '/' then
        table.insert(filtered, PARENT_DIR)
      end
      for _, d in ipairs(subdirs) do
        table.insert(filtered, d .. '/')
      end
    else
      local matches = vim.fn.matchfuzzy(subdirs, query)
      filtered = vim.tbl_map(function(d)
        return d .. '/'
      end, matches)
    end
    selected_idx = 1
    render()
  end

  local function set_dir(new_dir)
    current_dir = normalize(new_dir)
    subdirs = list_subdirs(current_dir)
    vim.api.nvim_win_set_config(input_win, { title = format_title(current_dir), title_pos = 'center' })
    vim.api.nvim_buf_set_lines(input_buf, 0, -1, false, { '' })
    update_filter()
  end

  local function close()
    vim.cmd('stopinsert')
    if vim.api.nvim_win_is_valid(input_win) then
      vim.api.nvim_win_close(input_win, true)
    end
    if vim.api.nvim_win_is_valid(list_win) then
      vim.api.nvim_win_close(list_win, true)
    end
  end

  local function enter_selected()
    local choice = filtered[selected_idx]
    if not choice then
      return
    end
    if choice == SELECT_CURR then
      close()
      on_select(current_dir)
    elseif choice == PARENT_DIR then
      set_dir(vim.fs.dirname(current_dir))
    else
      local subdir = choice:gsub('/$', '')
      set_dir(current_dir .. '/' .. subdir)
    end
  end

  vim.api.nvim_create_autocmd({ 'TextChangedI', 'TextChanged' }, {
    buffer = input_buf,
    callback = update_filter,
  })

  local function map(mode, lhs, rhs)
    vim.keymap.set(mode, lhs, rhs, { buffer = input_buf, nowait = true, silent = true })
  end

  for _, mode in ipairs({ 'i', 'n' }) do
    map(mode, '<C-n>', function()
      if #filtered > 0 then
        selected_idx = (selected_idx % #filtered) + 1
        render()
      end
    end)
    map(mode, '<Down>', function()
      if #filtered > 0 then
        selected_idx = (selected_idx % #filtered) + 1
        render()
      end
    end)
    map(mode, '<C-p>', function()
      if #filtered > 0 then
        selected_idx = ((selected_idx - 2) % #filtered) + 1
        render()
      end
    end)
    map(mode, '<Up>', function()
      if #filtered > 0 then
        selected_idx = ((selected_idx - 2) % #filtered) + 1
        render()
      end
    end)
    map(mode, '<CR>', enter_selected)
    map(mode, '<C-l>', enter_selected)
    map(mode, '<C-h>', function()
      set_dir(vim.fs.dirname(current_dir))
    end)
    map(mode, '<C-s>', function()
      local choice = filtered[selected_idx]
      local target = current_dir
      if choice and choice ~= SELECT_CURR and choice ~= PARENT_DIR then
        target = normalize(current_dir .. '/' .. choice:gsub('/$', ''))
      end
      close()
      on_select(target)
    end)
    map(mode, '<Esc>', close)
    map(mode, '<C-c>', close)
  end

  update_filter()
  vim.cmd('startinsert')
end

--- Add a project (opens filesystem navigator if no path is provided)
function M.add(path)
  local function save_project(target)
    target = normalize(target)
    if vim.fn.isdirectory(target) == 0 then
      vim.notify('Not a directory: ' .. target, vim.log.levels.ERROR)
      return
    end

    local projects = load_projects()
    for _, p in ipairs(projects) do
      if p == target then
        vim.notify('Project already registered: ' .. target, vim.log.levels.INFO)
        return
      end
    end

    table.insert(projects, 1, target)
    save_projects(projects)
    vim.notify('Added project: ' .. target, vim.log.levels.INFO)
  end

  if path and path ~= '' then
    save_project(path)
  else
    dir_picker(vim.fn.getcwd(), save_project)
  end
end

--- Remove a project by path, or pick one via fuzzy search
function M.remove(path)
  local projects = load_projects()
  local function do_remove(target)
    target = normalize(target)
    local updated = vim.tbl_filter(function(p)
      return p ~= target
    end, projects)
    if #updated == #projects then
      vim.notify('Project not found: ' .. target, vim.log.levels.WARN)
      return
    end
    save_projects(updated)
    vim.notify('Removed project: ' .. target, vim.log.levels.INFO)
  end

  if path and path ~= '' then
    do_remove(path)
  else
    fuzzy_picker({
      prompt = 'Remove Project',
      items = projects,
      on_select = do_remove,
    })
  end
end

--- Fuzzy search saved projects, cd into selection, and open fff
function M.switch()
  local projects = load_projects()
  fuzzy_picker({
    prompt = 'Switch Project',
    items = projects,
    on_select = function(selected)
      vim.api.nvim_set_current_dir(selected)

      -- Move selected project to top (MRU)
      local updated = { selected }
      for _, p in ipairs(projects) do
        if p ~= selected then
          table.insert(updated, p)
        end
      end
      save_projects(updated)

      local ok, fff = pcall(require, 'fff')
      if not ok then
        vim.notify('fff plugin is not installed or loaded', vim.log.levels.ERROR)
        return
      end

      if fff.change_indexing_directory then
        fff.change_indexing_directory(selected)
      end
      fff.find_files()
    end,
  })
end

function M.list()
  return load_projects()
end

return M
