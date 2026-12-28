scriptTitle = "Aurora Leve"
scriptAuthor = "Leve"
scriptVersion = 1
scriptDescription = "Descobre por que o Aurora esta lento, deixa mais leve e aceita controle remoto."
scriptIcon = "icon.png"
scriptPermissions = { "http", "filesystem", "sql", "settings" }

local REPO = "https://raw.githubusercontent.com/Gabrielbatman266/Xbox-leve/main/remoto/"
local ROOT = "Game:\\"
local BASE, UNDO, LAST
local R -- ultima analise
local restart = false

-- arquivos que podem impedir o Xbox ou o Aurora de ligar: nem ordem remota mexe
local BLOCKED = { ["launch.ini"] = true, ["aurora.xex"] = true, ["nova.xex"] = true, ["updflash.bin"] = true, ["nandflash.bin"] = true, ["xell.bin"] = true, ["content.db"] = true, ["settings.db"] = true }

local spread = table.unpack or unpack

local function try(f, ...)
	local ok, a = pcall(f, ...)
	if ok then return a end
	return nil
end

local function box(text, ...)
	local b = { ... }
	if #b == 0 then b = { "OK" } end
	local r = Script.ShowMessageBox(scriptTitle, text, spread(b))
	if not r or r.Canceled then return 0 end
	return r.Button or 0
end

local function status(text, n)
	Script.SetStatus(text)
	if n then Script.SetProgress(math.floor(n)) end
end

local function exists(p) return try(FileSystem.FileExists, p) == true end
local function rows(q)
	local t = try(Sql.ExecuteFetchRows, q)
	return type(t) == "table" and t or {}
end
local function len(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
local function mb(n) return string.format("%.1f MB", (n or 0) / 1048576) end

local function now()
	local t = try(Aurora.GetTime)
	if type(t) ~= "table" then return 0 end
	return ((t.Hour or 0) * 3600 + (t.Minute or 0) * 60 + (t.Second or 0)) * 1000 + (t.Milliseconds or 0)
end

local function since(t)
	local d = now() - t
	if d < 0 then d = d + 86400000 end -- virou a meia-noite
	return d
end

-- lista uma pasta: nome, se e pasta, tamanho
local function list(dir)
	local out = {}
	for _, e in pairs(try(FileSystem.GetFilesAndDirectories, dir .. "*") or {}) do
		if type(e) == "table" and e.Name and e.Name ~= "." and e.Name ~= ".." then
			local d = e.IsDirectory
			if d == nil then d = exists(dir .. e.Name .. "\\") end
			local s = 0
			if not d then s = tonumber(e.Size) or tonumber(try(FileSystem.GetFileSize, dir .. e.Name)) or 0 end
			out[#out + 1] = { name = e.Name, dir = d, size = s }
		end
	end
	return out
end

local function unsigned(n)
	n = tonumber(n) or 0
	if n < 0 then n = n + 4294967296 end
	return n
end

-- ------------------------------------------------------------ analise

-- nome de configuracao cujo valor nunca aparece no relatorio
local function secret(name, value)
	local n = name:lower()
	for _, w in ipairs({ "pass", "pwd", "key", "user", "login", "token", "mail", "tag", "xuid", "mac", "serial", "ssid", "account", "auth" }) do
		if n:find(w, 1, true) then return true end
	end
	if n:find("name", 1, true) and not (n:find("skin", 1, true) or n:find("layout", 1, true) or n:find("background", 1, true)) then return true end
	return n:find("ipadd", 1, true) ~= nil or n:find("^ip") ~= nil or n:find("ip$") ~= nil or tostring(value):find("%d+%.%d+%.%d+%.%d+") ~= nil or tostring(value):find("@", 1, true) ~= nil
end

-- configuracao que manda procurar coisas toda vez que o Aurora abre
local function scanSetting(name, value)
	local n = name:lower()
	local boot = n:find("scan", 1, true) and (n:find("boot", 1, true) or n:find("auto", 1, true) or n:find("start", 1, true))
	if not boot then return nil end
	local v = tostring(value):lower()
	if v == "1" then return "0" end
	if v == "true" then return tostring(value) == "True" and "False" or "false" end
	return nil
end

local function analyse()
	R = { settings = {}, scan = {}, gone = {}, orphan = {}, orphanSize = 0, paths = {}, off = 0 }

	status("Lendo a lista de jogos...", 5)
	local mounts, ids, items = {}, {}, {}
	for _, d in pairs(rows("SELECT DeviceId,MountPoint FROM MountedDevices")) do mounts[tostring(d.DeviceId)] = d.MountPoint end
	R.games = 0
	for _, v in pairs(rows("SELECT Id,Directory,Executable,TitleName,ScanPathId FROM ContentItems")) do
		R.games = R.games + 1
		ids[unsigned(v.Id)] = true
		local k = tostring(v.ScanPathId)
		items[k] = items[k] or {}
		table.insert(items[k], v)
	end
	for _, v in pairs(rows("SELECT Id FROM DvdCache")) do ids[unsigned(v.Id)] = true end

	-- jogo que saiu do disco mas continua na lista; mede tambem a demora de cada consulta
	local t, checked = now(), 0
	for _, sp in pairs(rows("SELECT Id,Path,DeviceId,Depth FROM ScanPaths")) do
		local m = mounts[tostring(sp.DeviceId)]
		local l = items[tostring(sp.Id)] or {}
		R.paths[#R.paths + 1] = { path = tostring(m or "?") .. tostring(sp.Path), depth = tonumber(sp.Depth) or 0, games = #l, on = m ~= nil }
		if not m then
			R.off = R.off + 1
		else
			local miss = {}
			for i, v in ipairs(l) do
				if Script.IsCanceled() then return false end
				if i % 10 == 0 then status("Conferindo " .. tostring(m) .. tostring(sp.Path), 5 + 25 * i / #l) end
				checked = checked + 1
				if not exists(m .. tostring(v.Directory) .. "\\" .. tostring(v.Executable)) then miss[#miss + 1] = v end
			end
			-- quase tudo sumido e sinal de disco com problema, nao de lista suja
			if #miss * 2 <= #l or #miss <= 2 then
				for _, v in ipairs(miss) do R.gone[#R.gone + 1] = { id = v.Id, name = tostring(v.TitleName) } end
			else
				R.weird = (R.weird or 0) + #miss
			end
		end
	end
	R.seek = checked > 0 and since(t) / checked or 0

	status("Medindo capas e imagens...", 30)
	local G = ROOT .. "Data\\GameData\\"
	local kind = { GC = 0, BK = 0, GL = 0, SS = 0 }
	local covers, folders = {}, list(G)
	R.data, R.folders = 0, 0
	for i, f in ipairs(folders) do
		if Script.IsCanceled() then return false end
		if i % 5 == 0 then status("Medindo capas e imagens...", 30 + 40 * i / #folders) end
		if f.dir then
			R.folders = R.folders + 1
			local sum = 0
			for _, a in ipairs(list(G .. f.name .. "\\")) do
				if not a.dir then
					sum = sum + a.size
					local k = a.name:sub(1, 2):upper()
					if kind[k] then kind[k] = kind[k] + a.size end
					if k == "GC" and #covers < 25 and a.size > 0 then covers[#covers + 1] = { p = G .. f.name .. "\\" .. a.name, s = a.size } end
				end
			end
			R.data = R.data + sum
			local _, id = f.name:match("^(%x%x%x%x%x%x%x%x)_(%x%x%x%x%x%x%x%x)$")
			if id and R.games > 0 and not ids[tonumber(id, 16)] then
				R.orphan[#R.orphan + 1] = G .. f.name
				R.orphanSize = R.orphanSize + sum
			end
		end
	end
	R.kind = kind

	status("Medindo a velocidade do disco...", 72)
	local bytes = 0
	t = now()
	for _, c in ipairs(covers) do try(Aurora.Md5HashFile, c.p); bytes = bytes + c.s end
	local d = since(t)
	R.cover = #covers > 0 and d / #covers or nil
	R.read = (#covers > 0 and d > 0) and bytes / 1048576 / (d / 1000) or nil
	local block, tmp = string.rep("LEVE", 262144), BASE .. "teste.tmp"
	t = now()
	local okw = true
	for _ = 1, 4 do okw = okw and try(FileSystem.WriteFile, tmp, block) end
	d = since(t)
	R.write = (okw and d > 0) and 4 / (d / 1000) or nil
	try(FileSystem.DeleteFile, tmp)

	status("Lendo as configuracoes...", 85)
	for _, k in ipairs({ { "sistema", "SystemSettings" }, { "usuario", "UserSettings" } }) do
		for _, s in pairs(rows("SELECT Name,Value FROM " .. k[2])) do
			local n, v = tostring(s.Name), tostring(s.Value)
			R.settings[#R.settings + 1] = { kind = k[1], name = n, value = v }
			local off = scanSetting(n, v)
			if off then R.scan[#R.scan + 1] = { kind = k[1], name = n, old = v, new = off } end
		end
	end
	R.rss = {}
	for _, f in pairs(rows("SELECT Id,Enabled FROM RSSFeeds")) do
		local e = tostring(f.Enabled):lower()
		if e == "1" or e == "true" then R.rss[#R.rss + 1] = f.Id end
	end
	R.trainers, R.tus, R.recent = len(rows("SELECT Id FROM Trainers")), len(rows("SELECT Id FROM TitleUpdates")), len(rows("SELECT Id FROM UserRecentGames"))

	R.logs, R.logSize = {}, 0
	for _, f in ipairs(list(ROOT .. "Data\\Logs\\")) do
		if not f.dir and f.size > 524288 then
			R.logs[#R.logs + 1] = ROOT .. "Data\\Logs\\" .. f.name
			R.logSize = R.logSize + f.size
		end
	end
	local function folder(p)
		local names = {}
		for _, f in ipairs(list(ROOT .. p .. "\\")) do names[#names + 1] = f.name .. (f.dir and "\\" or (" " .. mb(f.size))) end
		return names
	end
	R.plugins, R.skins, R.backs, R.layouts = folder("Plugins"), folder("Skins"), folder("User\\Backgrounds"), folder("Media\\Layouts")
	R.filters = #folder("User\\Scripts\\Content\\Filters") + #folder("User\\Scripts\\Filters")
	R.mem, R.temp, R.skin, R.ver = try(Aurora.GetMemoryInfo), try(Aurora.GetTemperatures), try(Aurora.GetCurrentSkin), try(Aurora.GetDashVersion)
	status("Pronto", 100)
	return true
end

-- o que pesa, do mais importante para o menos
local function findings()
	local f = {}
	local function add(t) f[#f + 1] = t end
	if R.cover and R.cover > 60 then add(string.format("Disco lento: %d ms para ler cada capa. O Aurora le centenas delas.", R.cover)) end
	if R.seek > 25 then add(string.format("Disco demora %d ms para achar cada jogo.", R.seek)) end
	if #R.scan > 0 then add("Procura jogos ou atualizacoes toda vez que abre.") end
	if R.games > 250 then add("Lista grande: " .. R.games .. " jogos para carregar.") end
	if #R.gone > 0 then add(#R.gone .. " jogos na lista que nao existem mais.") end
	if #R.orphan > 0 then add(#R.orphan .. " pastas de imagem de jogos apagados (" .. mb(R.orphanSize) .. ").") end
	if R.off > 0 then add(R.off .. " pasta(s) de jogos em disco desconectado.") end
	for _, p in ipairs(R.paths) do
		if p.on and p.depth > 4 then add("Procura fundo demais (" .. p.depth .. " niveis) em " .. p.path) end
	end
	if #R.rss > 0 then add(#R.rss .. " feed(s) de noticia buscados na internet.") end
	if #R.logs > 0 then add("Registros grandes: " .. mb(R.logSize) .. ".") end
	if R.data > 1073741824 then add("Imagens dos jogos ocupam " .. mb(R.data) .. ".") end
	if R.weird then add(R.weird .. " jogos nao responderam. Pode ser disco com defeito.") end
	return f
end

local function flat(t, depth)
	if type(t) ~= "table" then return tostring(t) end
	local o = {}
	for k, v in pairs(t) do
		local n = tostring(k)
		if not n:lower():find("serial") and (depth or 0) < 2 then o[#o + 1] = n .. "=" .. flat(v, (depth or 0) + 1) end
	end
	table.sort(o)
	return table.concat(o, " ")
end

local function report()
	local o = {}
	local function w(s) o[#o + 1] = s end
	w("AURORA LEVE 1")
	w("versao: " .. flat(R.ver)); w("skin: " .. flat(R.skin)); w("memoria: " .. flat(R.mem)); w("temperatura: " .. flat(R.temp))
	w(string.format("jogos=%d sumidos=%d estranhos=%d pastas_img=%d orfas=%d orfas_mb=%s", R.games, #R.gone, R.weird or 0, R.folders, #R.orphan, mb(R.orphanSize)))
	w(string.format("imagens=%s capas=%s fundos=%s icones=%s capturas=%s", mb(R.data), mb(R.kind.GC), mb(R.kind.BK), mb(R.kind.GL), mb(R.kind.SS)))
	w(string.format("busca_ms=%.1f capa_ms=%.1f leitura_mbs=%.1f escrita_mbs=%.1f", R.seek, R.cover or -1, R.read or -1, R.write or -1))
	w(string.format("trainers=%d tus=%d recentes=%d rss=%d filtros=%d logs=%s", R.trainers, R.tus, R.recent, #R.rss, R.filters, mb(R.logSize)))
	for _, p in ipairs(R.paths) do w("pasta: " .. p.path .. " nivel=" .. p.depth .. " jogos=" .. p.games .. (p.on and "" or " DESCONECTADO")) end
	for _, k in ipairs({ { "plugins", R.plugins }, { "skins", R.skins }, { "fundos", R.backs }, { "layouts", R.layouts } }) do w(k[1] .. ": " .. table.concat(k[2], ", ")) end
	w("[configuracoes]")
	for _, s in ipairs(R.settings) do
		w(s.kind .. "." .. s.name .. "=" .. (secret(s.name, s.value) and "(oculto)" or s.value:gsub("%c", " "):sub(1, 80)))
	end
	w("[achados]")
	for _, t in ipairs(findings()) do w("- " .. t) end
	return table.concat(o, "\n"):sub(1, 60000)
end

local function ready() return R ~= nil or analyse() end

local function showAnalysis()
	if not analyse() then return end
	try(FileSystem.WriteFile, BASE .. "relatorio.txt", report())
	local f = findings()
	local t = string.format("%d jogos   imagens: %s\nLer 1 capa: %s   achar 1 jogo: %d ms\n\n", R.games, mb(R.data), R.cover and string.format("%d ms", R.cover) or "?", R.seek)
	if #f == 0 then t = t .. "Nada pesado encontrado. Envie o relatorio para eu olhar mais fundo." end
	for i = 1, math.min(#f, 8) do t = t .. "- " .. f[i] .. "\n" end
	box(t)
end

-- ------------------------------------------------------------ deixar mais leve

local function setSetting(kind, name, value)
	local set = kind == "sistema" and Settings.SetSystem or Settings.SetUser
	local r = try(set, name, value)
	return type(r) == "table" and type(r[name]) == "table" and r[name].success == true
end

local function remember(line)
	local old = exists(UNDO) and try(FileSystem.ReadFile, UNDO) or ""
	return try(FileSystem.WriteFile, UNDO, (old or "") .. line .. "\n")
end

local function fixes()
	local f = {}
	local function add(label, on, run) f[#f + 1] = { label = label, on = on, run = run } end
	if #R.scan > 0 then
		add("Nao procurar jogos toda vez que abre", true, function()
			local n = 0
			for _, s in ipairs(R.scan) do
				-- anota antes de mudar: sem anotacao, nao muda
				if remember("set|" .. s.kind .. "|" .. s.name .. "|" .. s.old) and setSetting(s.kind, s.name, s.new) then n = n + 1 end
			end
			return n .. " de " .. #R.scan .. " configuracoes desligadas"
		end)
	end
	if #R.gone > 0 then
		add("Tirar da lista " .. #R.gone .. " jogos que nao existem", true, function()
			local n = 0
			for _, g in ipairs(R.gone) do if try(Sql.Execute, "DELETE FROM ContentItems WHERE Id = " .. tostring(g.id)) then n = n + 1 end end
			return n .. " jogos tirados da lista"
		end)
	end
	if #R.orphan > 0 then
		add("Apagar imagens de jogos que sairam (" .. mb(R.orphanSize) .. ")", true, function()
			local n = 0
			for i, p in ipairs(R.orphan) do
				status("Apagando imagens sem dono...", 100 * i / #R.orphan)
				if try(FileSystem.DeleteDirectory, p) then n = n + 1 end
			end
			return n .. " pastas apagadas"
		end)
	end
	if #R.rss > 0 then
		add("Desligar noticias da internet", true, function()
			local n = 0
			for _, id in ipairs(R.rss) do
				if remember("rss|" .. tostring(id)) and try(Sql.Execute, "UPDATE RSSFeeds SET Enabled = 0 WHERE Id = " .. tostring(id)) then n = n + 1 end
			end
			return n .. " feeds desligados"
		end)
	end
	if #R.logs > 0 then
		add("Apagar registros antigos (" .. mb(R.logSize) .. ")", true, function()
			local n = 0
			for _, p in ipairs(R.logs) do if try(FileSystem.DeleteFile, p) then n = n + 1 end end
			return n .. " registros apagados"
		end)
	end
	return f
end

local function lighten()
	if not ready() then return end
	local f = fixes()
	if #f == 0 then
		box("Nao achei nada seguro para mudar sozinho.\n\nEnvie o relatorio: com ele da para ver as configuracoes do seu Aurora e ir mais fundo.")
		return
	end
	while true do
		local items = { "APLICAR O QUE ESTA MARCADO" }
		for _, x in ipairs(f) do items[#items + 1] = (x.on and "[X]  " or "[  ]  ") .. x.label end
		local r = Script.ShowPopupList(scriptTitle, "", items)
		if not r or r.Canceled or not r.Selected then return end
		local k = tonumber(r.Selected.Key) or 0
		if k > 1 and f[k - 1] then
			f[k - 1].on = not f[k - 1].on
		elseif k == 1 then
			break
		end
	end
	local done = {}
	for _, x in ipairs(f) do if x.on then done[#done + 1] = "- " .. (try(x.run) or (x.label .. ": nao deu")) end end
	R = nil
	if #done == 0 then return end
	restart = true
	box("Feito:\n" .. table.concat(done, "\n") .. "\n\nQuando colocar jogo novo, use Content > Scan now nas configuracoes do Aurora.")
end

local function undo()
	if not exists(UNDO) then box("Nenhuma configuracao foi mudada."); return end
	if box("Voltar as configuracoes como eram antes?", "Voltar tudo", "Cancelar") ~= 1 then return end
	local lines, n, bad = {}, 0, 0
	for l in (try(FileSystem.ReadFile, UNDO) or ""):gmatch("[^\r\n]+") do lines[#lines + 1] = l end
	-- de tras para frente: o valor mais antigo ganha
	for i = #lines, 1, -1 do
		local ok
		local kind, name, old = lines[i]:match("^set|(.-)|(.-)|(.*)$")
		local id = lines[i]:match("^rss|(%-?%d+)$")
		if kind then ok = setSetting(kind, name, old) elseif id then ok = try(Sql.Execute, "UPDATE RSSFeeds SET Enabled = 1 WHERE Id = " .. id) end
		if ok then n = n + 1 else bad = bad + 1 end
	end
	if bad == 0 then try(FileSystem.DeleteFile, UNDO) end
	restart, R = true, nil
	box(n .. " configuracoes voltaram." .. (bad > 0 and ("\n" .. bad .. " nao voltaram; tente de novo.") or ""))
end

-- ------------------------------------------------------------ enviar e controle remoto

local function post(text)
	for _, u in ipairs({ "https://dpaste.com/api/v2/", "http://dpaste.com/api/v2/" }) do
		local r = try(Http.Post, u, { content = text, syntax = "text", expiry_days = "3" })
		local code = r and tostring(r.OutputData or ""):match("dpaste%.com/([%w%-]+)")
		if code then return code end
	end
	return nil
end

local function send()
	if not ready() then return end
	if box("O relatorio vai para o site dpaste.com e some em 3 dias. Quem tiver o codigo consegue ler.\n\nVao numeros do disco, pastas e configuracoes do Aurora. Senhas, chaves, nome de usuario e IP ficam de fora.", "Enviar", "Cancelar") ~= 1 then return end
	status("Enviando...")
	local text = report()
	try(FileSystem.WriteFile, BASE .. "relatorio.txt", text)
	local code = post(text)
	if code then
		box("Enviado!\n\nMande este endereco para o Claude:\n\ndpaste.com/" .. code)
	else
		box("Nao consegui enviar.\n\nTire foto da tela Analisar e mande no lugar.")
	end
end

local function md5file(p) return string.lower(try(Aurora.Md5HashFile, p) or "") end

local function fetch(name, rel, want)
	try(FileSystem.DeleteFile, BASE .. rel)
	local r = try(Http.Get, REPO .. name, rel)
	if not r or not r.Success or not exists(BASE .. rel) then return nil end
	if want and md5file(BASE .. rel) ~= want then return nil end
	local t = try(FileSystem.ReadFile, BASE .. rel)
	try(FileSystem.DeleteFile, BASE .. rel)
	return t
end

-- o disco como a ordem enxerga: arquivos de partida do console ficam fora
local function guarded(real)
	local g = {}
	local function free(p) return not BLOCKED[(tostring(p):match("[^\\/]+$") or ""):lower()] end
	-- pasta que contem o Aurora, ou a raiz de um disco, nao pode ser apagada nem movida
	local function smallDir(p)
		local s = tostring(p):gsub("/", "\\"):gsub("\\+$", "")
		return free(p) and s:match("^[^\\]+:\\.+") ~= nil and not exists(s .. "\\aurora.xex") and not exists(s .. "\\launch.ini")
	end
	for _, n in ipairs({ "ReadFile", "FileExists", "GetFileSize", "GetAttributes", "GetDrives", "GetFilesAndDirectories", "GetFiles", "GetDirectories", "CreateDirectory" }) do g[n] = real[n] end
	g.WriteFile = function(p, ...) return free(p) and real.WriteFile(p, ...) end
	g.DeleteFile = function(p) return free(p) and real.DeleteFile(p) end
	g.CopyFile = function(a, b, ...) return free(b) and real.CopyFile(a, b, ...) end
	g.MoveFile = function(a, b, ...) return free(a) and free(b) and real.MoveFile(a, b, ...) end
	g.Rename = function(a, b) return free(a) and free(b) and real.Rename(a, b) end
	g.DeleteDirectory = function(p) return smallDir(p) and real.DeleteDirectory(p) end
	g.MoveDirectory = function(a, ...) return smallDir(a) and real.MoveDirectory(a, ...) end
	g.CopyDirectory = function(a, b, ...) return smallDir(b) and real.CopyDirectory(a, b, ...) end
	return g
end

local function runOrder(src)
	local f, e = (loadstring or load)(src)
	if not f then return "erro na ordem: " .. tostring(e) end
	local real = FileSystem
	FileSystem = guarded(real)
	local ok, res = pcall(f, { BASE = BASE, ROOT = ROOT, rows = rows, list = list, status = status, setSetting = setSetting, remember = remember, restart = function() restart = true end,
		analyse = function() analyse(); return report() end })
	FileSystem = real
	if not ok then return "a ordem parou: " .. tostring(res) end
	return tostring(res == nil and "feito" or res)
end

local function remote()
	if box("O Xbox vai ficar esperando ordens do repositorio Xbox-leve no GitHub e fazer o que for pedido.\n\nO resultado vai para o dpaste.com por 3 dias. Deixe esta tela aberta; B para sair.", "Ligar", "Cancelar") ~= 1 then return end
	try(Script.SetCancelEnable, true)
	local last = try(FileSystem.ReadFile, LAST) or ""
	local msg = "Esperando ordens..."
	while not Script.IsCanceled() do
		local ini = fetch("ordem.ini", "ordem.tmp")
		local id = ini and ini:match("id=(%d+)")
		local want = ini and ini:match("md5=(%x+)")
		if not ini then
			status("Sem resposta do GitHub. Tentando de novo...")
		elseif id and want and id ~= "0" and id ~= last:match("%d+") then
			status("Ordem " .. id .. ": baixando")
			local src = fetch(id .. ".lua", "ordem.lua", want:lower())
			if src then
				-- anota antes de rodar: ordem que travar nao roda de novo sozinha
				last = id
				if not try(FileSystem.WriteFile, LAST, id) then msg = "Nao consegui anotar a ordem"; break end
				status("Ordem " .. id .. ": fazendo")
				local out = runOrder(src)
				status("Ordem " .. id .. ": enviando resultado")
				local code = post("ORDEM " .. id .. "\n" .. out)
				msg = "Ordem " .. id .. " feita. " .. (code and ("Codigo: dpaste.com/" .. code) or out:sub(1, 80))
				if restart then box(msg); return end
			end
			status(msg)
		else
			status(msg)
		end
		for _ = 1, 40 do
			if Script.IsCanceled() then break end
			try(Thread and Thread.Sleep or wait, 500)
		end
	end
end

-- ------------------------------------------------------------ menu

local function run()
	while true do
		status("Pronto", 100)
		local r = Script.ShowPopupList(scriptTitle, "", { "Analisar", "Deixar mais leve", "Voltar configuracoes", "Enviar relatorio para o Claude", "Controle remoto" })
		if not r or r.Canceled or not r.Selected then return end
		local k = tonumber(r.Selected.Key) or 0
		if k == 1 then showAnalysis() elseif k == 2 then lighten() elseif k == 3 then undo() elseif k == 4 then send() elseif k == 5 then
			remote()
			return
		end
		if restart then return end
	end
end

function main()
	BASE = Script.GetBasePath()
	if BASE:sub(-1) ~= "\\" then BASE = BASE .. "\\" end
	local at = BASE:lower():find("user\\scripts\\", 1, true)
	if at then ROOT = BASE:sub(1, at - 1) end
	UNDO, LAST = BASE .. "desfazer.txt", BASE .. "ultima.txt"
	local ok, err = pcall(run)
	if not ok then box("Algo deu errado. Tire uma foto desta tela:\n\n" .. tostring(err)) end
	if restart and box("Para valer, o Aurora precisa reiniciar.", "Reiniciar agora", "Depois") == 1 then Aurora.Restart() end
end
