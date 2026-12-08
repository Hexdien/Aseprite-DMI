-- Preparação única dos exemplos; o exportador não depende do Base.dmi.
-- aseprite -b --script tools/prepare_model.lua
local root = app.fs.joinPath(app.fs.filePath(debug.getinfo(1, "S").source:sub(2)), "..")
local dmi = assert(loadfile(app.fs.joinPath(root, "Aseprite2DmiSheet.lua")))("library")
local base = assert(io.open(app.fs.joinPath(root, "Model", "Base.dmi"), "rb"))
local bytes = base:read("*a")
base:close()
local states
local pos = 9
while pos <= #bytes do
	local size = string.unpack(">I4", bytes, pos)
	local kind = bytes:sub(pos + 4, pos + 7)
	if kind == "zTXt" and bytes:sub(pos + 8, pos + 19) == "Description\0" then
		states = dmi.parseStatesFromRawChunk(bytes:sub(pos, pos + size + 11))
		break
	end
	pos = pos + size + 12
end
assert(states and #states == 26, "O Base.dmi deve conter os 26 states esperados.")
local sprite = app.open(app.fs.joinPath(root, "Model", "Frames.aseprite"))
assert(sprite and #sprite.frames == 75, "O modelo deve conter 75 frames.")
local tags = {}
for _, tag in ipairs(sprite.tags) do tags[#tags + 1] = tag end
table.sort(tags, function(a, b) return a.fromFrame.frameNumber < b.fromFrame.frameNumber end)
assert(#tags == #states, "Número de tags diferente do Base.dmi.")
-- Valide toda a correspondência antes de alterar a cópia em memória.
for index, tag in ipairs(tags) do
	assert(tag.toFrame.frameNumber - tag.fromFrame.frameNumber + 1 == states[index].frames,
		"Quantidade de frames diferente na tag " .. tag.name)
end
for index, tag in ipairs(tags) do
	local state = states[index]
	local old = assert(dmi.parseDmiTagOptions(tag))
	local fields = { tag.data, "state=" .. state.name, "dirs=" .. state.dirs,
		"rewind=" .. (state.rewind and 1 or 0), "movement=" .. (state.movement and 1 or 0) }
	if state.loop ~= nil then fields[#fields + 1] = "loop=" .. state.loop end
	if state.dirs == 1 and old.sourceDirs then
		fields[#fields + 1] = "sources=" .. table.concat(old.sourceDirs, ",")
	end
	tag.data = table.concat(fields, "\n")
	for frame = tag.fromFrame.frameNumber, tag.toFrame.frameNumber do
		local delay = state.delays and state.delays[frame - tag.fromFrame.frameNumber + 1] or 1
		sprite.frames[frame].duration = delay / 10
	end
end
assert(dmi.collectTimelineModelFromSprite(sprite))
local output = app.params.output or app.fs.joinPath(root, "Model", "Frames-DMI.aseprite")
assert(app.fs.normalizePath(output) ~= app.fs.normalizePath(sprite.filename), "Use um destino diferente do original.")
sprite:saveAs(output)
sprite:close()
print("Cópia preparada: " .. output)
