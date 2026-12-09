-- 1. Disable zig.vim auto-formatting and error popups so ZLS / conform handle them
vim.g.zig_fmt_autosave = 0
vim.g.zig_fmt_parse_errors = 0

vim.pack.add({'https://github.com/ziglang/zig.vim'})

-- 2. Detect completion capabilities (supports blink.cmp, nvim-cmp, or built-in LSP)
local capabilities = vim.lsp.protocol.make_client_capabilities()
local has_blink, blink = pcall(require, 'blink.cmp')
if has_blink then
  capabilities = blink.get_lsp_capabilities(capabilities)
else
  local has_cmp, cmp_nvim_lsp = pcall(require, 'cmp_nvim_lsp')
  if has_cmp then
    capabilities = cmp_nvim_lsp.default_capabilities(capabilities)
  end
end

-- 3. Configure and enable ZLS using Neovim 0.12's native LSP API
vim.lsp.config('zls', {
  cmd = { 'zls' },
  filetypes = { 'zig', 'zir' },
  root_markers = { 'build.zig', 'build.zig.zon', '.git' },
  capabilities = capabilities,
  settings = {
    zls = {
      enable_build_on_save = true,
      zig_exe_path = vim.fn.exepath('zig'),
    },
  },
})
vim.lsp.enable('zls')

-- 4. Format .zig and .zon on save via conform.nvim (if installed) or native LSP
local has_conform, conform = pcall(require, 'conform')
if has_conform then
  conform.formatters_by_ft.zig = { 'zigfmt' }
  conform.formatters_by_ft.zon = { 'zigfmt' }
else
  vim.api.nvim_create_autocmd('BufWritePre', {
    group = vim.api.nvim_create_augroup('zig-lsp-fmt', { clear = true }),
    pattern = { '*.zig', '*.zon' },
    callback = function(args)
      vim.lsp.buf.format({ bufnr = args.buf, async = false })
    end,
  })
end

-- 5. Enable Neovim 0.12 built-in Treesitter highlighting when opening Zig files
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('zig-treesitter', { clear = true }),
  pattern = { 'zig', 'zon' },
  callback = function(args)
    pcall(vim.treesitter.start, args.buf)
  end,
})

-- 6. Optional: Register NixOS's codelldb if nvim-dap is installed
local has_dap, dap = pcall(require, 'dap')
local codelldb = vim.fn.exepath('codelldb')
if has_dap and codelldb ~= '' then
  dap.adapters.codelldb = {
    type = 'server',
    port = '${port}',
    executable = {
      command = codelldb,
      args = { '--port', '${port}' },
    },
  }
  dap.configurations.zig = {
    {
      name = 'Launch Zig binary',
      type = 'codelldb',
      request = 'launch',
      program = function()
        return vim.fn.input('Path to executable: ', vim.fn.getcwd() .. '/zig-out/bin/', 'file')
      end,
      cwd = '${workspaceFolder}',
      stopOnEntry = false,
      args = {},
    },
  }
end

