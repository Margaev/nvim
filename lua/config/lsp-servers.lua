-- jsonls shows `description` as plain text; `markdownDescription` renders the markdown in it.
local function with_markdown_descriptions(node)
  if type(node) ~= 'table' then
    return node
  end
  if type(node.description) == 'string' and node.markdownDescription == nil then
    node.markdownDescription = node.description
  end
  for _, child in pairs(node) do
    with_markdown_descriptions(child)
  end
  return node
end

-- jsonls schemas declared by project .nvim.lua files in vim.g.json_schemas.
-- Entry: { fileMatch, url } or { fileMatch, cmd, cwd }, where cmd prints the schema JSON.
local function project_json_schemas()
  local schemas = {}
  for i, s in ipairs(vim.g.json_schemas or {}) do
    if s.cmd then
      local res = vim.system(s.cmd, { cwd = s.cwd }):wait()
      if res.code == 0 then
        table.insert(schemas, { fileMatch = s.fileMatch, url = 'project:///' .. i .. '.json', schema = with_markdown_descriptions(vim.json.decode(res.stdout)) })
      else
        vim.notify('json schema ' .. i .. ': ' .. res.stderr, vim.log.levels.WARN)
      end
    else
      table.insert(schemas, s)
    end
  end
  return schemas
end

return {
  gopls = {},
  basedpyright = {
    settings = {
      basedpyright = {
        analysis = {
          exclude = { '**/__pycache__', '**/.git/**', '**/.venv/**' },
        },
      },
    },
  },
  tailwindcss = {},
  lua_ls = {
    settings = {
      Lua = {
        completion = {
          callSnippet = 'Replace',
        },
        diagnostics = { disable = { 'missing-fields' } },
      },
    },
  },
  jsonls = {
    on_init = function(client)
      local schemas = project_json_schemas()
      if #schemas == 0 then
        return
      end
      client.settings = vim.tbl_deep_extend('force', client.settings or {}, {
        json = { validate = { enable = true }, schemas = schemas },
      })
      client:notify('workspace/didChangeConfiguration', { settings = client.settings })
    end,
  },
  yamlls = {},
  tofu_ls = {},
  ruff = {},
  lemminx = {},
  jsonnet_ls = {
    -- jsonnet-language-server panics on non-file URIs (e.g. diffview://), so skip those buffers.
    root_dir = function(bufnr, on_dir)
      local name = vim.api.nvim_buf_get_name(bufnr)
      if name == '' or name:match '^%a[%w+.-]*://' then
        return
      end
      on_dir(vim.fs.root(bufnr, { 'jsonnetfile.json', '.git' }) or vim.fs.dirname(name))
    end,
  },
}
