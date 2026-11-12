return {
  "NeogitOrg/neogit",
  dependencies = {
    "nvim-lua/plenary.nvim", -- required
    "sindrets/diffview.nvim", -- optional - Diff integration
    "nvim-telescope/telescope.nvim", -- optional
  },
  config = function()
    require("neogit").setup({
      disable_hint = true,
      kind = "replace",
      treesitter_diff_highlight = true,
      commit_view = { kind = "tab" },
      integrations = {
        telescope = true,
        diffview = true,
      },
    })

    -- File headers (`modified src/x.cpp`) as full-width bars in the `//>` section-heading colors
    -- (config/section_headings.lua), with a blank line above. Neogit marks them with a NeogitDiffHeader
    -- line highlight.
    local headings = require("config.section_headings")
    local ns = vim.api.nvim_create_namespace("neogit_file_pills")
    local spacer_ns = vim.api.nvim_create_namespace("neogit_file_spacers")
    local header_rows = {} -- buf -> { [row] = true, first = row, stats = row }

    -- ponytail: scans every highlight extmark of the buffer per redraw; cache by changedtick if large diffs lag.
    local function find_header_rows(buf)
      local rows = {}
      local marks = vim.api.nvim_buf_get_extmarks(buf, -1, 0, -1, { details = true, type = "highlight" })
      for _, m in ipairs(marks) do
        if m[4].hl_group == "NeogitDiffHeader" then
          rows[m[2]] = true
          rows.first = math.min(rows.first or m[2], m[2])
        end
      end
      -- `26 files changed, ...` starts the file list; with the blank line before it, it goes on Mantle.
      if rows.first then
        local lines = vim.api.nvim_buf_get_lines(buf, 0, rows.first, false)
        for i, line in ipairs(lines) do
          if line:match("^%d+ files? changed") then
            rows.stats = (lines[i - 1] == "") and i - 2 or i - 1
            break
          end
        end
      end
      return rows
    end

    -- Virtual lines can't be ephemeral, so spacers are real extmarks, redone when the header rows change.
    local function place_spacers(buf, rows)
      vim.api.nvim_buf_clear_namespace(buf, spacer_ns, 0, -1)
      for row in pairs(rows) do
        local above = type(row) == "number" and row > 0 and vim.api.nvim_buf_get_lines(buf, row - 1, row, false)[1]
        if above and above ~= "" then
          vim.api.nvim_buf_set_extmark(buf, spacer_ns, row, 0, { virt_lines = { { { "" } } }, virt_lines_above = true })
        end
      end
    end

    -- Rows Neogit paints with these line highlights (or their Highlight/Cursor variants) get rounded ends.
    local ROUNDED = { "NeogitHunkHeader", "NeogitCommitViewHeader" }
    local LEFT_CAP, RIGHT_CAP = "\u{E0B6}", "\u{E0B4}"

    --- Highlight group for a cap of Group's background over Under's background.
    local function cap_name(group, under) return group .. "Cap" .. under end

    -- Conventional commit types and their catppuccin colors.
    local COMMIT_TYPES = {
      feat = "green", fix = "red", hotfix = "red", refactor = "lavender", perf = "peach", docs = "blue", test = "yellow",
      style = "pink", build = "teal", ci = "teal", chore = "overlay2", revert = "maroon",
    }

    -- Commit info and file list on catppuccin's Crust; caps for every rounded row over Normal and Crust.
    local function set_hl()
      local ok, palettes = pcall(require, "catppuccin.palettes")
      local themed = ok and (vim.g.colors_name or ""):match("^catppuccin")
      local palette = themed and palettes.get_palette() or {}
      vim.api.nvim_set_hl(0, "NeogitOverviewBg", { bg = palette.crust or "NONE" })
      vim.api.nvim_set_hl(0, "NeogitOverviewStatsBg", { bg = palette.mantle or "NONE" })
      for kind, color in pairs(COMMIT_TYPES) do
        local hl = palette[color] and { fg = palette[color], bold = true } or { link = "Special" }
        vim.api.nvim_set_hl(0, "NeogitCommitType" .. kind, hl)
      end
      for _, base in ipairs(ROUNDED) do
        for _, group in ipairs({ base, base .. "Highlight", base .. "Cursor" }) do
          for _, under in ipairs({ "Normal", "NeogitOverviewBg", "NeogitOverviewStatsBg" }) do
            local fg = vim.api.nvim_get_hl(0, { name = group, link = false }).bg
            local bg = vim.api.nvim_get_hl(0, { name = under, link = false }).bg
            vim.api.nvim_set_hl(0, cap_name(group, under), { fg = fg, bg = bg or "NONE" })
          end
        end
      end
    end
    set_hl()
    vim.api.nvim_create_autocmd("ColorScheme", { callback = set_hl })

    --- The rounded line highlight Neogit shows on Row (the highest-priority one), or nil.
    local function rounded_group(buf, row)
      local best, best_priority
      for _, m in ipairs(vim.api.nvim_buf_get_extmarks(buf, -1, { row, 0 }, { row, 0 }, { details = true })) do
        local group, priority = m[4].hl_group or "", m[4].priority or 0
        for _, base in ipairs(ROUNDED) do
          if group:sub(1, #base) == base and (not best_priority or priority > best_priority) then
            best, best_priority = group, priority
          end
        end
      end
      return best
    end

    -- Neogit ignores the `#offset!` in after/queries/cpp/highlights.scm, so the faint `///` marker would
    -- cover the whole doc comment. In Neogit windows the marker takes the doc text color instead.
    local diff_hl_ns = vim.api.nvim_create_namespace("neogit_diff_hl")
    vim.api.nvim_set_hl(diff_hl_ns, "@comment.documentation.marker", { link = "@comment.documentation" })

    vim.api.nvim_set_decoration_provider(ns, {
      on_win = function(_, win, buf)
        if not vim.bo[buf].filetype:match("^Neogit") then return false end
        if vim.api.nvim_get_hl_ns({ winid = win }) ~= diff_hl_ns then
          vim.schedule(function()
            if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_set_hl_ns(win, diff_hl_ns) end
          end)
        end
        local rows = find_header_rows(buf)
        if not vim.deep_equal(rows, header_rows[buf]) then
          header_rows[buf] = rows
          vim.schedule(function()
            if vim.api.nvim_buf_is_valid(buf) then place_spacers(buf, rows) end
          end)
        end
      end,
      on_line = function(_, win, buf, row)
        local rows = header_rows[buf] or {}
        -- `feat`, `fix`, ... in commit rows (they start with an oid) in their type color.
        local subject = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
        local start, kind = subject:match("^%W*%x%x%x%x%x%x%x+%s.-()(%l+)[(!:]")
        if kind and COMMIT_TYPES[kind] then
          vim.api.nvim_buf_set_extmark(buf, ns, row, start - 1, {
            end_col = start - 1 + #kind,
            hl_group = "NeogitCommitType" .. kind,
            priority = 200,
            ephemeral = true,
          })
        end
        local width = vim.api.nvim_win_get_width(win) - vim.fn.getwininfo(win)[1].textoff - 1
        -- Commit info on Crust, then the file list on Mantle, both above the first file.
        local first = rows.first
        -- The blank line before the first file stays outside the panel.
        local panel_end = first and (vim.api.nvim_buf_get_lines(buf, first - 1, first, false)[1] == "" and first - 1 or first)
        local in_panel = first and row < panel_end and vim.bo[buf].filetype:match("^Neogit%a*View$")
        local panel_bg = in_panel and (rows.stats and row >= rows.stats and "NeogitOverviewStatsBg" or "NeogitOverviewBg")
        if in_panel then
          vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
            end_row = row + 1,
            hl_group = panel_bg,
            hl_eol = true,
            priority = 100,
            ephemeral = true,
          })
        end

        local group = rounded_group(buf, row)
        if group then
          local under = panel_bg or "Normal"
          local cap = cap_name(group, under)
          -- Inline virtual text can't be ephemeral, so the cap overlays the line redrawn one cell to the right.
          local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
          vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
            virt_text = { { LEFT_CAP, cap }, { line, group } },
            virt_text_pos = "overlay",
            ephemeral = true,
          })
          vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
            virt_text = { { RIGHT_CAP, cap }, { " ", under } },
            virt_text_win_col = width - 1,
            ephemeral = true,
          })
        end

        if not rows[row] then return end
        local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
        vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
          virt_text = headings.bar(" " .. line .. " ", width),
          virt_text_pos = "overlay",
          ephemeral = true,
        })
      end,
    })

    -- `■■■■■■□□□□ ▲net (+added -deleted)` at the right edge for every file, commit and section title (their sum),
    -- and a working / parent / main summary under Head/Push, after ~/.zshrc `gds`. Commits show no author or
    -- date: Neogit's margin is off.
    -- ponytail: staged renames get no count; numstat lists them as `old => new`.
    local stat_ns = vim.api.nvim_create_namespace("neogit_diffstat")
    local summary_ns = vim.api.nvim_create_namespace("neogit_diffstat_summary")
    local diffstats = {} -- buf -> { ui = Ui, unstaged = {[path] = {add, del}}, staged, untracked, commits = {[oid] = ...}, summary }
    local stat_rows = {} -- buf -> { [row] = { stat = {add, del} } }
    -- In memory only, so Neogit's saved margin setting is untouched.
    require("neogit.lib.state").state["margin--visibility"] = false
    local BAR_CELLS = 10
    local BAR_FIRST_CELL_LINES = 15

    --- Adds `add\tdel\tpath` numstat lines into Stats; binary files count as 0.
    local function add_numstat(stats, lines, key_of)
      for _, line in ipairs(lines) do
        local add, del, path = line:match("^(%S+)\t(%S+)\t(.+)$")
        local key = add and key_of(path)
        if key then
          local s = stats[key] or { 0, 0 }
          stats[key] = { s[1] + (tonumber(add) or 0), s[2] + (tonumber(del) or 0) }
        end
      end
    end

    local function sum(stats)
      local total = { 0, 0 }
      for _, s in pairs(stats) do
        total[1], total[2] = total[1] + s[1], total[2] + s[2]
      end
      return total
    end

    --- Virt-text chunks for a block ` ■■■■■■■□□□ ▲n (+a -d) `, fixed width so stacked rows form one rectangle.
    --- The bar grows with the square root of lines changed: 1 cell up to 15, 2 up to 60, all 10 from 1216.
    --- Its split is add vs del. Group is the highlight prefix: NeogitStatPill, or NeogitStatTotal for section totals.
    local function stat_chunks(s, group)
      group = group or "NeogitStatPill"
      local add, del = s[1], s[2]
      local changed, net = add + del, add - del
      local cells = math.min(BAR_CELLS, math.ceil(math.sqrt(changed / BAR_FIRST_CELL_LINES)))
      local green = changed > 0 and math.floor((add * cells + changed / 2) / changed) or 0
      local red = cells - green
      local net_text, net_hl = "=0", group .. "SubtleText"
      if net > 0 then
        net_text, net_hl = "▲" .. net, group .. "Add"
      elseif net < 0 then
        net_text, net_hl = "▼" .. -net, group .. "Del"
      end
      local counts = ("(+%d -%d)"):format(add, del)
      return {
        { " ", group },
        { ("■"):rep(green), group .. "Add" },
        { ("■"):rep(red), group .. "Del" },
        { (" "):rep(BAR_CELLS - green - red) .. " ", group },
        { (" "):rep(6 - vim.fn.strdisplaywidth(net_text)) .. net_text, net_hl },
        { (" "):rep(math.max(0, 14 - #counts)) .. " (", group .. "Paren" },
        { "+" .. add, group .. "Add" },
        { " ", group },
        { "-" .. del, group .. "Del" },
        { ") ", group .. "Paren" },
      }
    end

    -- Stats blocks on the CursorLine color, section totals on Surface0, numbers and bar in Neogit's diff colors.
    local function set_pill_hl()
      local ok, palettes = pcall(require, "catppuccin.palettes")
      local palette = ok and (vim.g.colors_name or ""):match("^catppuccin") and palettes.get_palette() or {}
      local function fg(name) return vim.api.nvim_get_hl(0, { name = name, link = false }).fg end
      local fallback = vim.api.nvim_get_hl(0, { name = "CursorLine", link = false }).bg
      for group, bg in pairs({ NeogitStatPill = fallback, NeogitStatTotal = palette.surface0 or fallback }) do
        vim.api.nvim_set_hl(0, group, { bg = bg })
        vim.api.nvim_set_hl(0, group .. "Add", { fg = fg("NeogitDiffAdditions"), bg = bg })
        vim.api.nvim_set_hl(0, group .. "Del", { fg = fg("NeogitDiffDeletions"), bg = bg })
        vim.api.nvim_set_hl(0, group .. "SubtleText", { fg = fg("NeogitSubtleText"), bg = bg })
        vim.api.nvim_set_hl(0, group .. "Paren", { fg = palette.surface2 or fg("NeogitSubtleText"), bg = bg })
      end
      vim.api.nvim_set_hl(0, "NeogitStatParent", palette.yellow and { fg = palette.yellow } or { link = "Type" })
      -- Upright: some italic fonts join `cl` into one glyph.
      vim.api.nvim_set_hl(0, "NeogitStatClean", { fg = fg("NeogitSubtleText") })
      vim.api.nvim_set_hl(0, "NeogitStatDim", { fg = fg("NeogitSubtleText"), italic = true })
      vim.api.nvim_set_hl(0, "NeogitStatBase", palette.blue and { fg = palette.blue } or { link = "Function" })
    end
    set_pill_hl()
    vim.api.nvim_create_autocmd("ColorScheme", { callback = set_pill_hl })

    local function chunks_width(chunks)
      local width = 0
      for _, c in ipairs(chunks) do
        width = width + vim.fn.strdisplaywidth(c[1])
      end
      return width
    end

    --- The branch this one is stacked on: the nearest ancestor with another branch on it, often main.
    -- ponytail: blocks on one `git log`; make it async if status refreshes stutter in big repos.
    local function find_parent_branch(root, current)
      if current == "main" then return { ref = "main", name = "main" } end
      local log = vim.system({
        "git", "log", "-n", "50", "--simplify-by-decoration", "--decorate=full",
        "--decorate-refs=refs/heads", "--decorate-refs=refs/remotes", "--format=%D", "HEAD",
      }, { cwd = root, text = true }):wait()
      for _, line in ipairs(vim.split(log.stdout or "", "\n")) do
        for ref in line:gmatch("[^, ]+") do
          local name = ref:match("^refs/heads/(.+)") or ref:match("^refs/remotes/[^/]+/(.+)")
          if name and name ~= current and name ~= "HEAD" then return { ref = ref, name = name } end
        end
      end
      return { ref = "main", name = "main" }
    end

    local update_summary -- defined after place_summary

    local function fetch_diffstats(status)
      local buf, ui = status.buffer.handle, status.buffer.ui
      local current = require("neogit.lib.git").repo.state.head.branch or "HEAD"
      local parent = find_parent_branch(status.root, current)
      local oids = {}
      for _, section in ipairs(ui.item_index) do
        for _, item in ipairs(section.items) do
          if item.commit then table.insert(oids, item.commit.oid) end
        end
      end
      local cmds = {
        unstaged = { "git", "diff", "--numstat" },
        staged = { "git", "diff", "--cached", "--numstat" },
        -- `path\0count` per untracked text file.
        untracked = { "sh", "-c", "git ls-files -o --exclude-standard -z | xargs -0 -r grep -IHZc '^'" },
        working = { "git", "diff", "--numstat", "HEAD" },
        branch = { "git", "diff", "--numstat", parent.ref .. "...HEAD" },
        main = { "git", "diff", "--numstat", "--merge-base", "main" },
        own = current ~= "main" and { "git", "rev-list", parent.ref .. "..HEAD" } or nil,
        -- `behind\tahead` in commits.
        parent_counts = { "git", "rev-list", "--left-right", "--count", parent.ref .. "...HEAD" },
        main_counts = { "git", "rev-list", "--left-right", "--count", "main...HEAD" },
        commits = #oids > 0 and vim.list_extend({ "git", "show", "--numstat", "--format=@%H" }, oids) or nil,
      }
      local out, pending = {}, vim.tbl_count(cmds)
      for key, cmd in pairs(cmds) do
        vim.system(cmd, { cwd = status.root, text = true }, function(res)
          out[key] = res.code == 0 and vim.split(res.stdout or "", "\n") or nil
          pending = pending - 1
          if pending > 0 then return end
          vim.schedule(function()
            local stats = { ui = ui, unstaged = {}, staged = {}, untracked = {}, commits = {} }
            add_numstat(stats.unstaged, out.unstaged or {}, function(path) return path end)
            add_numstat(stats.staged, out.staged or {}, function(path) return path end)
            for _, line in ipairs(out.untracked or {}) do
              local path, count = line:match("^(.+)%z(%d+)$")
              if path then stats.untracked[path] = { tonumber(count), 0 } end
            end
            local oid
            for _, line in ipairs(out.commits or {}) do
              oid = line:match("^@(%x+)$") or oid
              add_numstat(stats.commits, { line }, function() return oid end)
            end

            local function total_of(key, with_untracked)
              if not out[key] then return nil end
              local files = {}
              add_numstat(files, out[key], function(path) return path end)
              local s = sum(files)
              if with_untracked then s[1] = s[1] + sum(stats.untracked)[1] end
              return s
            end
            local function branch_hl(name)
              if name == "main" then return "NeogitStatBase" end
              return name == current and "NeogitBranch" or "NeogitStatParent"
            end
            local function branch_label(base, counts_key, with_working)
              local label = { { current, branch_hl(current) } }
              if with_working then
                vim.list_extend(label, { { " + ", "NeogitSubtleText" }, { "working", "NeogitStatBase" } })
              end
              vim.list_extend(label, { { " < ", "NeogitSubtleText" }, { base, branch_hl(base) } })
              local behind, ahead = ((out[counts_key] or {})[1] or ""):match("^(%d+)%s+(%d+)$")
              if ahead then table.insert(label, { "  ↑" .. ahead, "NeogitSubtleText" }) end
              if behind and behind ~= "0" then table.insert(label, { " ↓" .. behind, "DiagnosticWarn" }) end
              return label
            end
            if out.own then
              stats.own = {}
              for _, oid in ipairs(out.own) do
                if oid ~= "" then stats.own[oid] = true end
              end
            end
            stats.summary = {
              { { { "working", "NeogitStatBase" } }, total_of("working", true) },
              { branch_label(parent.name, "parent_counts"), current ~= "main" and total_of("branch") or nil },
              { branch_label("main", "main_counts", true), current ~= "main" and total_of("main", true) or nil },
            }

            diffstats[buf] = stats
            if not vim.api.nvim_buf_is_valid(buf) then return end
            update_summary(buf, vim.fn.bufwinid(buf), true)
            vim.api.nvim__redraw({ buf = buf, valid = false })
          end)
        end)
      end
    end

    --- Untracked item stats; Neogit lists a directory of untracked files as `dir/`.
    local function untracked_stat(stats, name)
      if not name:match("/$") then return stats.untracked[name] end
      local s
      for path, file in pairs(stats.untracked) do
        if path:sub(1, #name) == name then s = { (s and s[1] or 0) + file[1], 0 } end
      end
      return s
    end

    local summary_widths = {} -- buf -> window width the summary was laid out for

    --- Summary rows as virt-lines below Row, stats at the right edge like the item rows. Virt-lines can't be
    --- ephemeral, so on_win re-places them when the row or the width changes.
    local function place_summary(buf, row, summary, width)
      vim.api.nvim_buf_clear_namespace(buf, summary_ns, 0, -1)
      summary_widths[buf] = width
      local shown = vim.tbl_filter(function(entry) return entry[2] ~= nil end, summary)
      local lines = {}
      for _, entry in ipairs(shown) do
        local label = type(entry[1]) == "table" and vim.deepcopy(entry[1]) or { { entry[1] } }
        local clean = entry[2][1] == 0 and entry[2][2] == 0
        local stats = clean and { { "clean ", "NeogitStatClean" } } or stat_chunks(entry[2])
        local gap = math.max(1, width - chunks_width(label) - chunks_width(stats))
        table.insert(lines, vim.list_extend(vim.list_extend(label, { { (" "):rep(gap) } }), stats))
      end
      if #lines == 0 then return end
      table.insert(lines, 1, { { "" } })
      table.insert(lines, 2, { { "Branch changes", "NeogitSectionHeader" } })
      vim.api.nvim_buf_set_extmark(buf, summary_ns, row, 0, { virt_lines = lines })
    end

    --- Places the summary below Head/Push when its row or the window width changed, or when Force.
    function update_summary(buf, win, force)
      local stats = diffstats[buf]
      if not stats or not vim.api.nvim_win_is_valid(win) then return end
      -- Head/Push end on the blank line before the first section.
      local first = stats.ui.item_index[1] and stats.ui.item_index[1].first
      local row = first and first - 3
      if not row or row < 0 then return end
      -- Neogit replaces every line on render, which drops the mark to row 0, so check where it is.
      local mark = vim.api.nvim_buf_get_extmarks(buf, summary_ns, 0, -1, {})[1]
      local width = vim.api.nvim_win_get_width(win) - vim.fn.getwininfo(win)[1].textoff
      if force or not mark or mark[2] ~= row or summary_widths[buf] ~= width then
        place_summary(buf, row, stats.summary, width)
      end
    end

    -- Neogit's render just dropped the virt-line marks to row 0. Put them back before the next redraw, since
    -- on_win can only schedule that and one frame would show the layout without them.
    vim.api.nvim_create_autocmd("User", {
      pattern = "NeogitStatusRefreshed",
      callback = function()
        local status = require("neogit.buffers.status").instance()
        if not (status and status.buffer) then return end
        local buf = status.buffer.handle
        header_rows[buf] = find_header_rows(buf)
        place_spacers(buf, header_rows[buf])
        update_summary(buf, vim.fn.bufwinid(buf))
        fetch_diffstats(status)
      end,
    })

    vim.api.nvim_set_decoration_provider(stat_ns, {
      -- Rows move on every fold toggle, so they are looked up from Neogit's item index per redraw.
      on_win = function(_, win, buf)
        local stats = diffstats[buf]
        if not stats then return false end
        local rows = {}
        for _, section in ipairs(stats.ui.item_index) do
          local total
          for _, item in ipairs(section.items) do
            local s
            if item.commit then
              s = stats.commits[item.commit.oid]
            elseif section.name == "untracked" then
              s = untracked_stat(stats, item.name)
            elseif stats[section.name] then
              s = stats[section.name][item.name]
            end
            -- Commits already on the parent branch are dimmed, so this branch's own commits stand out.
            local dim = item.commit and stats.own and not stats.own[item.commit.oid]
            if s or dim then rows[item.first - 1] = { stat = s, dim = dim } end
            if s then
              total = { (total and total[1] or 0) + s[1], (total and total[2] or 0) + s[2] }
            end
          end
          -- A sum over commits says little, so only file sections get one.
          if total and not section.items[1].commit then rows[section.first - 1] = { stat = total, group = "NeogitStatTotal" } end
        end
        stat_rows[buf] = rows

        -- Folds and resizes move it without a refresh.
        vim.schedule(function()
          if vim.api.nvim_buf_is_valid(buf) then update_summary(buf, win) end
        end)
      end,
      on_line = function(_, win, buf, row)
        local entry = stat_rows[buf][row]
        if not entry then return end
        if entry.dim then
          vim.api.nvim_buf_set_extmark(buf, stat_ns, row, 0, {
            end_row = row + 1,
            hl_group = "NeogitStatDim",
            priority = 300,
            ephemeral = true,
          })
        end
        if not entry.stat then return end
        local width = vim.api.nvim_win_get_width(win) - vim.fn.getwininfo(win)[1].textoff
        local chunks = stat_chunks(entry.stat, entry.group)
        local col = width - chunks_width(chunks)
        -- Text that runs under the block ends in `…` one cell before it.
        local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
        if vim.fn.strdisplaywidth(line) >= col then
          table.insert(chunks, 1, { "… " })
          col = col - 2
        end
        vim.api.nvim_buf_set_extmark(buf, stat_ns, row, 0, {
          virt_text = chunks,
          virt_text_win_col = col,
          hl_mode = "combine",
          ephemeral = true,
        })
      end,
    })
  end,
}
