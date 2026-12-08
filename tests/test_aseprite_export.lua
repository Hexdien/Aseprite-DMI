-- Execute: aseprite -b --script tests/test_aseprite_export.lua
local root = app.fs.joinPath(app.fs.filePath(debug.getinfo(1, "S").source:sub(2)), "..")
local dmi = assert(loadfile(app.fs.joinPath(root, "Aseprite2DmiSheet.lua")))("library")
local output = app.params.output or app.fs.joinPath(app.fs.tempPath, "aseprite-dmi-integration.dmi")
local function read(path)
	local file = assert(io.open(path, "rb")); local bytes = file:read("*a"); file:close(); return bytes
end
local function readStates(path)
	local bytes = read(path)
	local pos = 9
	while pos <= #bytes do
		local size = string.unpack(">I4", bytes, pos)
		if bytes:sub(pos + 4, pos + 7) == "zTXt" and bytes:sub(pos + 8, pos + 19) == "Description\0" then
			local chunk = bytes:sub(pos, pos + size + 11)
			assert(string.unpack(">I4", chunk, #chunk - 3) == dmi.crc32(chunk:sub(5, -5)))
			return dmi.parseStatesFromRawChunk(chunk)
		end
		pos = pos + size + 12
	end
	error("Description ausente")
end
local function imageFromDmi(path)
	local pngPath = output .. ".png"
	local file = assert(io.open(pngPath, "wb")); assert(file:write(read(path))); file:close()
	local image = Image { fromFile = pngPath }
	os.remove(pngPath)
	return image
end
local function sameStates(actual, expected)
	assert(#actual == #expected, "Número de states")
	for index, state in ipairs(expected) do
		for _, key in ipairs { "name", "dirs", "frames", "loop", "rewind", "movement" } do
			assert(actual[index][key] == state[key], "State " .. index .. ": " .. key)
		end
		for frame = 1, state.frames do
			local delay = state.delays and state.delays[frame] or 1
			assert(math.abs(actual[index].delays[frame] - delay) < 0.000001, "Delay " .. index .. ":" .. frame)
		end
	end
end

local sprite = Sprite(2, 2, ColorMode.RGB)
for frame = 2, 5 do sprite:newEmptyFrame() end
local directions = { "South", "North", "East", "West", "Southeast", "Southwest", "Northeast", "Northwest" }
local groups = {}
for dir, name in ipairs(directions) do
	local group = sprite:newGroup(); group.name = name
	local layer = sprite:newLayer(); layer.name = "drawing"; layer.parent = group
	for frame = 1, 5 do
		local image = Image(2, 2)
		image:clear(app.pixelColor.rgba(dir * 25, frame * 30, 90, 255))
		sprite:newCel(layer, frame, image)
	end
	local hidden = sprite:newLayer(); hidden.parent = group; hidden.name = "reference"; hidden.isVisible = false
	local overlay = Image(2, 2); overlay:clear(app.pixelColor.rgba(255, 255, 255, 255))
	sprite:newCel(hidden, 1, overlay)
	group.isVisible = false
	groups[#groups + 1] = group
end
local one = sprite:newTag(1, 2); one.name = "uma"; one.data = 'state=\ndirs=1\nsources=E,W\nloop=2\nrewind=1'
local four = sprite:newTag(3, 4); four.name = 'ataque "forte"\\teste'; four.data = 'dirs=4\nmovement=1'
local eight = sprite:newTag(5, 5); eight.name = "oito"; eight.data = 'dirs=8'
for frame, duration in ipairs { 0.1, 0.25, 0.12, 0.3, 0.08 } do sprite.frames[frame].duration = duration end
local beforeFrame, beforeLayer = app.frame, app.layer
local beforeSprites = #app.sprites
local model = assert(dmi.exportTimelineToFile(sprite, output, nil, 6))
assert(#app.sprites == beforeSprites and app.activeSprite == sprite)
assert(app.frame == beforeFrame and app.layer == beforeLayer)
for _, group in ipairs(groups) do assert(not group.isVisible, "Visibilidade do mestre alterada") end
assert(#model.tiles == 18)
local states = readStates(output)
sameStates(states, model.states)
local image = imageFromDmi(output)
assert(image.width == 12 and image.height == 6)
local expectedDirections = { 3, 4, 1, 2, 3, 4, 1, 2, 3, 4, 1, 2, 3, 4, 5, 6, 7, 8 }
local expectedFrames = { 1, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 5, 5, 5, 5 }
for index, dir in ipairs(expectedDirections) do
	local x, y = (index - 1) % 6 * 2, math.floor((index - 1) / 6) * 2
	assert(image:getPixel(x, y) == app.pixelColor.rgba(dir * 25, expectedFrames[index] * 30, 90, 255), "Tile fora de ordem: " .. index)
end
-- Validação não pode truncar um destino existente.
local goodBytes = read(output)
groups[8].name = "sem direção"
local invalid, err = dmi.exportTimelineToFile(sprite, output)
assert(not invalid and err:find("Noroeste", 1, true))
assert(read(output) == goodBytes)
groups[8].name = "Northwest"
local duplicate = sprite:newLayer(); duplicate.name = "South"
invalid, err = dmi.exportTimelineToFile(sprite, output)
assert(not invalid and err:find("mais de uma", 1, true))
assert(read(output) == goodBytes)
sprite:deleteLayer(duplicate)
-- Blend/alpha e cel deslocada são tratados pelo renderer; falta de cel é transparência.
local south = groups[1].layers[1]
south:cel(3).opacity = 128
south:cel(3).position = Point(1, 1)
assert(dmi.exportTimelineToFile(sprite, output, nil, 6))
image = imageFromDmi(output)
assert(app.pixelColor.rgbaA(image:getPixel(4, 0)) == 0)
assert(app.pixelColor.rgbaA(image:getPixel(5, 1)) == 128)
sprite:close()

-- O fixture preparado preserva todos os nomes, opções, delays e a ordem do Base.
local fixture = app.open(app.fs.joinPath(root, "Model", "Frames-DMI.aseprite"))
model = assert(dmi.exportTimelineToFile(fixture, output))
assert(#model.tiles == 276 and #model.states == 26)
sameStates(readStates(output), readStates(app.fs.joinPath(root, "Model", "Base.dmi")))
image = imageFromDmi(output)
assert(image.width == 544 and image.height == 544)
fixture:close()
print("OK — Aseprite real: pixels e ordem de 1/4/8 direções, alpha, visibilidade, validação, round-trip e 26 states do Base.dmi")
os.remove(output)
