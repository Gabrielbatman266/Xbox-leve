scriptTitle = "Central Leve"
scriptAuthor = "Leve"
scriptVersion = 1
scriptDescription = "Instala e atualiza mods, scripts, aplicativos e configuracoes direto do GitHub."
scriptIcon = "icon.png"
scriptPermissions = { "http", "filesystem", "sql", "settings" }

local REPO = "https://raw.githubusercontent.com/Gabrielbatman266/Xbox-leve/"
local BASE, TMP, STATE, BACKUP
local state, order, catalog = {}, {}, {}
local commit = ""
local needRestart, needRefresh, selfUpdated = false, false, false

-- arquivos que podem impedir o Xbox ou o Aurora de ligar nunca sao tocados
local BLOCKED = { ["launch.ini"] = true, ["aurora.xex"] = true, ["updflash.bin"] = true, ["nandflash.bin"] = true, ["xell.bin"] = true, ["content.db"] = true, ["settings.db"] = true }

local spread = table.unpack or unpack

local function box(text, ...)
	local btn = { ... }
	if #btn == 0 then btn = { "OK" } end
	local r = Script.ShowMessageBox(scriptTitle, text, spread(btn))
	if not r or r.Canceled then return 0 end
	return r.Button or 0
end

local function status(text, n)
	Script.SetStatus(text)
	if n then Script.SetProgress(n) end
end

local function try(f, ...)
	local ok, a = pcall(f, ...)
	if ok then return a end
	return nil
end

local function exists(p) return try(FileSystem.FileExists, p) == true end
local function md5(p)
	if not exists(p) then return "" end
	return string.lower(try(Aurora.Md5HashFile, p) or "")
end

-- ------------------------------------------------------------ ini

local function parse(text)
	local out, names, cur = {}, {}, nil
	for line in (tostring(text or "") .. "\n"):gmatch("(.-)\r?\n") do
		local s = line:match("^%[([^%]]+)%]%s*$")
		if s then
			cur = {}
			out[s] = cur
			names[#names + 1] = s
		elseif cur then
			local k, v = line:match("^([^=;#]-)%s*=%s*(.-)%s*$")
			if k and k ~= "" then cur[k] = v end
		end
	end
	return out, names
end

local function saveState()
	local t = {}
	for _, id in ipairs(order) do
		local p = state[id]
		if p then
			t[#t + 1] = "[" .. id .. "]"
			t[#t + 1] = "nome=" .. p.nome
			t[#t + 1] = "versao=" .. p.versao
			t[#t + 1] = "chave=" .. p.chave
			for i, f in ipairs(p.files) do t[#t + 1] = "f" .. i .. "=" .. f.dst .. "|" .. f.bak end
			for i, c in ipairs(p.conf) do t[#t + 1] = "c" .. i .. "=" .. c.kind .. "|" .. c.name .. "|" .. c.old end
		end
	end
	return try(FileSystem.WriteFile, STATE, table.concat(t, "\n") .. "\n")
end

local function loadState()
	local ini, names = parse(try(FileSystem.ReadFile, STATE))
	for _, id in ipairs(names) do
		local s = ini[id]
		local p = { nome = s.nome or id, versao = s.versao or "", chave = s.chave or "", files = {}, conf = {} }
		local i = 1
		while s["f" .. i] do
			local d, b = s["f" .. i]:match("^(.-)|(.*)$")
			if d then p.files[#p.files + 1] = { dst = d, bak = b } end
			i = i + 1
		end
		i = 1
		while s["c" .. i] do
			local k, n, o = s["c" .. i]:match("^(.-)|(.-)|(.*)$")
			if k then p.conf[#p.conf + 1] = { kind = k, name = n, old = o } end
			i = i + 1
		end
		state[id] = p
		order[#order + 1] = id
	end
end

-- ------------------------------------------------------------ download

function HttpProgressRoutine(total, done, reason)
	if Script.IsCanceled() then return 1 end
	if total and total > 0 then Script.SetProgress(done, total) end
	return 0
end

-- baixa para Downloads e so aceita se o conteudo for igual ao publicado
local function download(url, name, want)
	local rel, abs = "Downloads\\" .. name, TMP .. name
	for _ = 1, 2 do
		try(FileSystem.DeleteFile, abs)
		local r
		if Http.GetEx then r = try(Http.GetEx, url, HttpProgressRoutine, rel) end
		if not r or not r.Success then r = try(Http.Get, url, rel) end
		if r and r.Success and exists(abs) and (not want or md5(abs) == want) then return abs end
		if Script.IsCanceled() then return nil end
	end
	try(FileSystem.DeleteFile, abs)
	return nil
end

local function loadCatalog()
	local abs = download(REPO .. "main/catalogo.ini", "catalogo.ini")
	if not abs then return false end
	local ini, names = parse(try(FileSystem.ReadFile, abs))
	local g = ini["catalogo"]
	if not g or g.formato ~= "1" or not g.commit or not g.commit:match("^[%w%-]+$") then return false end
	commit = g.commit
	for _, id in ipairs(names) do
		if id ~= "catalogo" then
			local s = ini[id]
			local p = { id = id, nome = s.nome or id, tipo = s.tipo or "", versao = s.versao or "?", chave = s.chave or "", descricao = s.descricao or "", novidades = s.novidades or "",
				titulo = s.titulo, exige = s.exige or "", pasta = s.pasta or "", auto = s.auto == "sim", extrair = s.extrair == "sim", files = {}, conf = {} }
			local i = 1
			while s["a" .. i] do
				local h, size, url, path = s["a" .. i]:match("^(%x+)|(%d+)|([^|]+)|(.+)$")
				if h then p.files[#p.files + 1] = { md5 = h:lower(), size = tonumber(size), url = url, path = path } end
				i = i + 1
			end
			p.total = i - 1
			i = 1
			while s["c" .. i] do
				local k, n, v = s["c" .. i]:match("^(%a+)|([%w_]+)|(.*)$")
				if k then p.conf[#p.conf + 1] = { kind = k, name = n, value = v } end
				i = i + 1
			end
			catalog[#catalog + 1] = p
		end
	end
	return true
end

-- ------------------------------------------------------------ destinos

local function join(...)
	local out = ""
	for _, p in ipairs({ ... }) do
		p = tostring(p or ""):gsub("/", "\\"):gsub("^\\+", ""):gsub("\\+$", "")
		if p ~= "" then out = out .. p .. "\\" end
	end
	return out
end

local function rows(q) return try(Sql.ExecuteFetchRows, q) or {} end

local function mount(device)
	for _, d in pairs(rows("SELECT MountPoint FROM MountedDevices WHERE DeviceId = \"" .. tostring(device) .. "\"")) do return d.MountPoint end
	return nil
end

-- pastas do jogo, pelo TitleID, no banco do proprio Aurora
local function gameDirs(title, need)
	local out, seen = {}, {}
	local n = tonumber(title or "", 16)
	if not n then return out end
	for _, it in pairs(rows("SELECT Directory,ScanPathId FROM ContentItems WHERE TitleId = " .. string.format("%d", n))) do
		for _, sp in pairs(rows("SELECT DeviceId FROM ScanPaths WHERE Id = " .. tostring(it.ScanPathId))) do
			local m = mount(sp.DeviceId)
			if m then
				local dir = join(m, it.Directory)
				if not seen[dir:lower()] and exists(dir .. need) then
					seen[dir:lower()] = true
					out[#out + 1] = dir
				end
			end
		end
	end
	return out
end

local function mainDrive()
	for _, d in ipairs({ "Hdd1:\\", "Usb0:\\", "Usb1:\\" }) do
		if exists(d) then return d end
	end
	return nil
end

local SCAN = { app = { "Applications", "Apps" }, homebrew = { "Homebrew", "Homebrew" }, emulador = { "Emulators", "Emulators" } }

local function targets(p)
	if p.tipo == "jogo" then return gameDirs(p.titulo, p.exige) end
	if p.tipo == "script" then
		if p.id == "central" then return { BASE } end
		return { join(BASE:gsub("[^\\]+\\$", ""), p.pasta) }
	end
	if p.tipo == "aurora" then
		local root = BASE:lower():find("user\\scripts\\", 1, true)
		if not root then return {} end
		return { join(BASE:sub(1, root - 1), p.pasta) }
	end
	if SCAN[p.tipo] then
		for _, sp in pairs(rows("SELECT Path,DeviceId FROM ScanPaths WHERE ScriptData = \"" .. SCAN[p.tipo][1] .. "\"")) do
			local m = mount(sp.DeviceId)
			if m then return { join(m, sp.Path, p.pasta) } end
		end
		local d = mainDrive()
		if d then return { join(d, SCAN[p.tipo][2], p.pasta) } end
		return {}
	end
	if p.tipo == "disco" then
		local d = mainDrive()
		if d then return { join(d, p.pasta) } end
	end
	return {}
end

local function safe(path)
	if path:find("[:/|%*%?\"<>%c]") or path:find("^\\") or path:find("\\\\") then return false end
	for part in path:gmatch("[^\\]+") do
		if part == "." or part == ".." or #part > 42 then return false end
	end
	return not BLOCKED[(path:match("[^\\]+$") or ""):lower()]
end

local function makeDirs(dst)
	local cur
	for part in dst:gmatch("([^\\]+)\\") do
		cur = (cur or "") .. part .. "\\"
		if not cur:match("^[^\\]+:\\$") and not exists(cur) then try(FileSystem.CreateDirectory, cur) end
	end
end

-- ------------------------------------------------------------ instalar

local function setSetting(kind, name, value)
	local get = kind == "sistema" and Settings.GetSystem or Settings.GetUser
	local set = kind == "sistema" and Settings.SetSystem or Settings.SetUser
	local now = try(get, name)
	if type(now) ~= "table" or type(now[name]) ~= "table" or now[name].value == nil then return nil end
	local old = tostring(now[name].value)
	if old == value then return old end
	local r = try(set, name, value)
	if type(r) == "table" and type(r[name]) == "table" and r[name].success then return old end
	return nil
end

local function restore(files)
	local ok = true
	for i = #files, 1, -1 do
		local f = files[i]
		if f.bak ~= "" then
			if exists(f.bak) then
				if try(FileSystem.CopyFile, f.bak, f.dst, true) then try(FileSystem.DeleteFile, f.bak) else ok = false end
			end
		elseif exists(f.dst) then
			if not try(FileSystem.DeleteFile, f.dst) then ok = false end
		end
	end
	return ok
end

local function current(p)
	local s = state[p.id]
	if s then return s.chave == p.chave end
	return false
end

-- extrai um pacote zip/7z e devolve a lista do que saiu
local function extract(abs, name)
	try(FileSystem.DeleteDirectory, TMP .. "x\\")
	local zip = try(ZipFile.OpenFile, "Downloads\\" .. name)
	if not zip then return nil end
	local ok = try(zip.Extract, zip, "Downloads\\x\\")
	try(FileSystem.DeleteFile, abs)
	if not ok then return nil end
	local out = {}
	local function walk(rel)
		for _, e in pairs(try(FileSystem.GetFilesAndDirectories, TMP .. "x\\" .. rel .. "*") or {}) do
			if e.Name ~= "." and e.Name ~= ".." then
				local r = rel .. e.Name
				local isDir = e.IsDirectory
				if isDir == nil then isDir = exists(TMP .. "x\\" .. r .. "\\") end
				if isDir then
					walk(r .. "\\")
				else
					out[#out + 1] = { tmp = TMP .. "x\\" .. r, path = r }
				end
			end
		end
	end
	walk("")
	if #out == 0 then return nil end
	return out
end

-- devolve nil se deu certo, ou o motivo da falha; em falha tudo volta ao que era
local function install(p)
	if p.total ~= #p.files then return "o catalogo veio com problema" end
	local dirs = {}
	if #p.files > 0 then
		dirs = targets(p)
		if #dirs == 0 then
			if p.tipo == "jogo" then return "o jogo nao foi encontrado no Aurora (em pasta aberta)" end
			return "nao achei onde instalar"
		end
	end
	for _, f in ipairs(p.files) do
		if not safe(f.path) or not f.url:match("^[%w%%%-%._~/]+$") or f.url:find("..", 1, true) then return "arquivo nao permitido: " .. f.path end
	end

	-- 1) baixa tudo antes de mexer em qualquer coisa
	local ready = {}
	for i, f in ipairs(p.files) do
		status(p.nome .. ": baixando " .. i .. " de " .. #p.files)
		local name = "p" .. i .. (p.extrair and (f.path:match("%.%w+$") or "") or ".tmp")
		local abs = download(REPO .. commit .. "/" .. f.url, name, f.md5)
		if not abs then return "o download falhou ou veio incompleto" end
		if p.extrair then
			status(p.nome .. ": extraindo")
			local list = extract(abs, name)
			if not list then return "nao consegui extrair o pacote" end
			for _, e in ipairs(list) do
				if not safe(e.path) then return "arquivo nao permitido: " .. e.path end
				-- tira da pasta x, que e apagada no proximo zip
				local keep = TMP .. "e" .. (#ready + 1) .. ".tmp"
				try(FileSystem.DeleteFile, keep)
				if not try(FileSystem.MoveFile, e.tmp, keep, true) then return "nao consegui extrair o pacote" end
				ready[#ready + 1] = { tmp = keep, path = e.path, md5 = md5(keep) }
			end
		else
			ready[#ready + 1] = { tmp = abs, path = f.path, md5 = f.md5 }
		end
	end

	-- 2) copia guardando o que ja existia
	local old = state[p.id]
	local had, kept = {}, {}
	if old then for _, f in ipairs(old.files) do had[f.dst:lower()] = f end end
	local rec = { nome = p.nome, versao = p.versao, chave = "", files = {}, conf = {} }
	local undo = {}
	local err
	makeDirs(BACKUP .. p.id .. "\\")
	local n = 0
	for _, dir in ipairs(dirs) do
		for _, r in ipairs(ready) do
			n = n + 1
			status(p.nome .. ": instalando", math.floor(100 * n / (#dirs * #ready)))
			local dst = dir .. r.path
			local prev = had[dst:lower()]
			local bak = prev and prev.bak or ""
			if md5(dst) ~= r.md5 then
				makeDirs(dst)
				local tmpbak = ""
				if exists(dst) then
					tmpbak = BACKUP .. p.id .. "\\u" .. n .. ".bak"
					if not try(FileSystem.CopyFile, dst, tmpbak, true) then err = "nao consegui guardar o arquivo antigo"; break end
				end
				undo[#undo + 1] = { dst = dst, bak = tmpbak }
				try(FileSystem.CopyFile, r.tmp, dst, true)
				if md5(dst) ~= r.md5 then err = "nao consegui gravar em " .. dir; break end
				-- arquivo que ja estava la antes do pacote: fica guardado para quando remover
				if not prev and tmpbak ~= "" then
					local i = 1
					while exists(BACKUP .. p.id .. "\\o" .. i .. ".bak") do i = i + 1 end
					bak = BACKUP .. p.id .. "\\o" .. i .. ".bak"
					if not try(FileSystem.CopyFile, tmpbak, bak, true) then err = "nao consegui guardar o arquivo antigo"; break end
				end
			end
			kept[dst:lower()] = true
			rec.files[#rec.files + 1] = { dst = dst, bak = bak }
		end
		if err then break end
	end
	if err then
		restore(undo)
		return err
	end
	for _, f in ipairs(undo) do if f.bak ~= "" then try(FileSystem.DeleteFile, f.bak) end end
	if not try(FileSystem.FileExists, BASE) then return "a pasta da Central sumiu" end

	-- 3) tira arquivos que a versao nova nao usa mais
	if old then
		local gone = {}
		for _, f in ipairs(old.files) do if not kept[f.dst:lower()] then gone[#gone + 1] = f end end
		restore(gone)
	end

	-- 4) configuracoes do Aurora
	local first = {}
	if old then for _, c in ipairs(old.conf) do first[c.kind .. c.name] = c.old end end
	local failed = 0
	for _, c in ipairs(p.conf) do
		local was = setSetting(c.kind, c.name, c.value)
		if was then
			rec.conf[#rec.conf + 1] = { kind = c.kind, name = c.name, old = first[c.kind .. c.name] or was }
			needRestart = true
		else
			failed = failed + 1
		end
	end
	rec.chave = p.chave
	if not old then order[#order + 1] = p.id end
	state[p.id] = rec
	if not saveState() then return "instalou, mas nao consegui anotar a instalacao" end
	if p.id == "central" then selfUpdated = true end
	if p.tipo == "script" or p.tipo == "aurora" then needRestart = needRestart or p.id ~= "central" end
	if SCAN[p.tipo] then needRefresh = true end
	if failed > 0 then return failed .. " configuracao(oes) nao existem neste Aurora; o resto foi aplicado" end
	return nil
end

local function remove(id)
	local s = state[id]
	local ok = restore(s.files)
	for _, c in ipairs(s.conf) do
		setSetting(c.kind, c.name, c.old)
		needRestart = true
	end
	if ok then
		try(FileSystem.DeleteDirectory, BACKUP .. id .. "\\")
		state[id] = nil
		for i, o in ipairs(order) do if o == id then table.remove(order, i) break end end
		saveState()
	end
	return ok
end

-- instalado na mao antes (pendrive): se ja esta igual, so anota
local function adopt(p)
	if state[p.id] or #p.files == 0 or p.extrair or #p.conf > 0 or p.total ~= #p.files then return end
	local dirs, files = targets(p), {}
	if #dirs == 0 then return end
	for _, d in ipairs(dirs) do
		for _, f in ipairs(p.files) do
			if not safe(f.path) or md5(d .. f.path) ~= f.md5 then return end
			files[#files + 1] = { dst = d .. f.path, bak = "" }
		end
	end
	state[p.id] = { nome = p.nome, versao = p.versao, chave = p.chave, files = files, conf = {} }
	order[#order + 1] = p.id
	saveState()
end

-- ------------------------------------------------------------ telas

local function updateAll()
	local done, bad = {}, {}
	for _, p in ipairs(catalog) do
		-- atualiza o que ja esta instalado e instala sozinho o que for marcado auto=sim
		local want = state[p.id] or (p.auto and (p.tipo ~= "jogo" or #targets(p) > 0))
		if want and not current(p) then
			local err = install(p)
			if err then
				bad[#bad + 1] = p.nome .. ": " .. err
			else
				done[#done + 1] = p.nome .. " " .. p.versao .. (p.novidades ~= "" and ("\n   " .. p.novidades) or "")
			end
			if selfUpdated or Script.IsCanceled() then break end
		end
	end
	return done, bad
end

local function label(p)
	if not state[p.id] then return "[ novo ]  " .. p.nome end
	if current(p) then return "[ ok ]  " .. p.nome .. "  " .. p.versao end
	return "[ atualizar ]  " .. p.nome .. "  " .. p.versao
end

local function details(p)
	local s = state[p.id]
	local size = 0
	for _, f in ipairs(p.files) do size = size + f.size end
	local text = p.nome .. "  " .. p.versao .. "\n" .. p.descricao .. "\n\n" .. string.format("Tamanho: %.1f MB", size / 1048576)
	if s then text = text .. "\nInstalado: " .. s.versao end
	if p.tipo == "disco" then text = text .. "\n\nEste pacote grava na raiz do disco." end
	local b
	if not s then
		b = box(text, "Instalar", "Voltar")
		if b ~= 1 then return end
	elseif p.id == "central" then
		b = box(text, "Reinstalar", "Voltar")
		if b ~= 1 then return end
	else
		b = box(text, "Reinstalar", "Remover", "Voltar")
		if b == 2 then
			if box("Remover " .. p.nome .. "?\n\nOs arquivos antigos voltam para o lugar.", "Remover", "Voltar") == 1 then
				box(remove(p.id) and "Removido." or "Nao consegui remover tudo. Tente de novo.")
			end
			return
		end
		if b ~= 1 then return end
	end
	local err = install(p)
	box(err and ("Nao deu certo: " .. err) or (p.nome .. " instalado!"))
end

local function info()
	local v = try(Aurora.GetDashVersion)
	local ver = type(v) == "table" and (tostring(v.Major) .. "." .. tostring(v.Minor)) or tostring(v)
	local t = "Aurora: " .. ver .. "\nPasta: " .. BASE .. "\nIP: " .. tostring(try(Aurora.GetIPAddress)) .. "\nCatalogo: " .. commit:sub(1, 7)
	for _, p in ipairs(catalog) do
		if p.tipo == "jogo" then t = t .. "\n" .. p.nome .. ": " .. (targets(p)[1] or "jogo nao encontrado") end
	end
	box(t)
end

local function run()
	if Aurora.HasInternetConnection() ~= true then
		box("O Xbox esta sem internet.\n\nO que ja esta instalado continua funcionando.")
		return
	end
	try(FileSystem.DeleteDirectory, TMP)
	makeDirs(TMP)
	loadState()
	status("Lendo o GitHub...", 5)
	if not loadCatalog() then
		box("Nao consegui ler o catalogo do GitHub.\n\nConfira a internet. Se o DashLaunch estiver com 'liveblock' ligado, ele pode estar bloqueando.")
		return
	end
	for _, p in ipairs(catalog) do adopt(p) end

	local done, bad = updateAll()
	if selfUpdated then
		box("A Central Leve foi atualizada.\n\nAbra de novo para continuar.")
		return
	end
	if #done + #bad > 0 then
		local t = #done > 0 and ("Atualizado:\n" .. table.concat(done, "\n")) or ""
		if #bad > 0 then t = t .. (t ~= "" and "\n\n" or "") .. "Nao deu certo:\n" .. table.concat(bad, "\n") end
		box(t)
	end

	while true do
		status("Pronto", 100)
		local items = {}
		for _, p in ipairs(catalog) do items[#items + 1] = label(p) end
		-- pacote apagado do GitHub continua podendo ser removido aqui
		local orphan = {}
		for _, id in ipairs(order) do
			local found = false
			for _, p in ipairs(catalog) do if p.id == id then found = true end end
			if not found then
				orphan[#orphan + 1] = id
				items[#items + 1] = "[ saiu do GitHub ]  " .. state[id].nome
			end
		end
		items[#items + 1] = "Informacoes"
		local r = Script.ShowPopupList(scriptTitle, "Nada no catalogo ainda", items)
		if not r or r.Canceled or not r.Selected then break end
		local k = tonumber(r.Selected.Key) or 0
		if catalog[k] then
			details(catalog[k])
			if selfUpdated then break end
		elseif orphan[k - #catalog] then
			local id = orphan[k - #catalog]
			if box("Remover " .. state[id].nome .. "?", "Remover", "Voltar") == 1 then box(remove(id) and "Removido." or "Nao consegui remover tudo.") end
		else
			info()
		end
	end
end

function main()
	BASE = string.sub(Script.GetBasePath(), 1, -1)
	if BASE:sub(-1) ~= "\\" then BASE = BASE .. "\\" end
	TMP, STATE, BACKUP = BASE .. "Downloads\\", BASE .. "instalados.ini", BASE .. "Backup\\"
	local ok, err = pcall(run)
	if TMP then try(FileSystem.DeleteDirectory, TMP) end
	if not ok then box("Algo deu errado. Tire uma foto desta tela:\n\n" .. tostring(err)) end
	if needRefresh then try(Script.RefreshListOnExit or Script.SetRefreshListOnExit, true) end
	if needRestart and not selfUpdated and box("Para valer, o Aurora precisa reiniciar.", "Reiniciar agora", "Depois") == 1 then Aurora.Restart() end
end
