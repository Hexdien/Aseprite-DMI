local scriptPath = arg[0]:match("^(.*[/\\])") or ""
local dmi = dofile(scriptPath .. "../Aseprite2DmiSheet.lua")

local testsRun = 0

local function assertEqual(actual, expected, label)
	testsRun = testsRun + 1
	if actual ~= expected then
		error(string.format("%s\nesperado: %s\nrecebido: %s", label, tostring(expected), tostring(actual)), 2)
	end
end

assertEqual(dmi.crc32("123456789"), 0xCBF43926, "CRC-32 conhecido")
assertEqual(dmi.adler32("Wikipedia"), 0x11E60398, "Adler-32 conhecido")

local original = "metadado DMI com acentuação e mais de um bloco " .. string.rep("x", 70000)
local compressed = dmi.deflateZlibStored(original)
assertEqual(dmi.inflateZlib(compressed), original, "round-trip zlib com múltiplos blocos")

local model = {
	width = 32,
	height = 32,
	states = {
		{ name = "idle", dirs = 4, frames = 1 },
		{
			name = 'ataque "forte"',
			dirs = 1,
			frames = 2,
			delays = { 1, 2.5 },
			loop = 1,
			rewind = true,
			movement = true,
		},
	},
}

local description, totalTiles = dmi.serializeDmiDescription(model)
assertEqual(totalTiles, 6, "contagem de tiles")
assertEqual(
	description,
	'# BEGIN DMI\n'
		.. 'version = 4.0\n'
		.. '\twidth = 32\n'
		.. '\theight = 32\n'
		.. 'state = "idle"\n'
		.. '\tdirs = 4\n'
		.. '\tframes = 1\n'
		.. 'state = "ataque \\"forte\\""\n'
		.. '\tdirs = 1\n'
		.. '\tframes = 2\n'
		.. '\tdelay = 1,2.5\n'
		.. '\tloop = 1\n'
		.. '\trewind = 1\n'
		.. '\tmovement = 1\n'
		.. '# END DMI\n',
	"serialização DMI"
)

local states = dmi.parseDmiMetadataText(description)
assertEqual(#states, 2, "quantidade de states parseados")
assertEqual(states[2].name, 'ataque "forte"', "nome escapado parseado")
assertEqual(states[2].frames, 2, "frames parseados")
assertEqual(states[2].delays[2], 2.5, "delays parseados")
assertEqual(states[2].loop, 1, "loop parseado")
assertEqual(states[2].rewind, true, "rewind parseado")
assertEqual(states[2].movement, true, "movement parseado")

local signature = "\137PNG\r\n\26\n"
local ihdr = assert(dmi.makePngChunk("IHDR", string.rep("\0", 13)))
local idat = assert(dmi.makePngChunk("IDAT", "pixels"))
local iend = assert(dmi.makePngChunk("IEND", ""))
local png = signature .. ihdr .. idat .. iend
local withMetadata = assert(dmi.upsertDmiDescription(png, description))
local ztxtPos = assert(withMetadata:find("zTXt", 1, true))
local idatPos = assert(withMetadata:find("IDAT", 1, true))
assertEqual(ztxtPos < idatPos, true, "zTXt inserido antes de IDAT")

local replacement = assert(dmi.upsertDmiDescription(withMetadata, "novo"))
local first = assert(replacement:find("zTXt", 1, true))
assertEqual(replacement:find("zTXt", first + 1, true), nil, "zTXt Description substituído sem duplicar")

local invalid, validationError = dmi.serializeDmiDescription({ width = 32, height = 32, states = {
	{ name = "x", dirs = 2, frames = 1 },
} })
assertEqual(invalid, nil, "direções inválidas rejeitadas")
assertEqual(type(validationError), "string", "erro de validação legível")

local tagOptions = assert(dmi.parseDmiTagOptions({
	name = "nome visual",
	data = "state=crashingleg\ndirs=1\nsources=S,NE,O\nrewind=1\nmovement=sim\nloop=2",
}))
assertEqual(tagOptions.name, "crashingleg", "state configurado no User Data")
assertEqual(tagOptions.dirs, 1, "dirs configurado no User Data")
assertEqual(table.concat(tagOptions.sourceDirs, ","), "Sul,Nordeste,Oeste", "sources normalizadas")
assertEqual(tagOptions.rewind, true, "rewind configurado")
assertEqual(tagOptions.movement, true, "movement configurado")
assertEqual(tagOptions.loop, 2, "loop configurado")

local timelineModel = assert(dmi.buildTimelineDmiModel(32, 32, 3, {
	{ name = "idle", data = "dirs=4", fromFrame = 1, toFrame = 1 },
	{
		name = "visual [1]",
		data = "state=roundhouse-kick\ndirs=1\nsources=SE,NW",
		fromFrame = 2,
		toFrame = 3,
	},
}, { 0.1, 0.2, 0.15 }))
assertEqual(#timelineModel.states, 2, "states coletados da timeline")
assertEqual(#timelineModel.tiles, 6, "tiles coletados da timeline")
assertEqual(timelineModel.states[1].delays[1], 1, "segundos convertidos para delay DMI")
assertEqual(timelineModel.states[2].delays[2], 1.5, "delay fracionário preservado")
assertEqual(timelineModel.states[2].tiles[1].dir, "Sudeste", "primeira source aplicada")
assertEqual(timelineModel.states[2].tiles[2].dir, "Noroeste", "segunda source aplicada")
local timelineDescription, timelineTileTotal = dmi.serializeDmiDescription(timelineModel)
assertEqual(type(timelineDescription), "string", "modelo da timeline serializável")
assertEqual(timelineTileTotal, #timelineModel.tiles, "metadados e folha possuem a mesma contagem")

local eightDirections = assert(dmi.buildTimelineDmiModel(32, 32, 1, {
	{ name = "oito", data = "dirs=8", fromFrame = 1, toFrame = 1 },
}, { 0.1 }))
local directionOrder = {}
for _, tile in ipairs(eightDirections.tiles) do
	directionOrder[#directionOrder + 1] = tile.dir
end
assertEqual(
	table.concat(directionOrder, ","),
	"Sul,Norte,Leste,Oeste,Sudeste,Sudoeste,Nordeste,Noroeste",
	"ordem das oito direções"
)

local gapModel, gapError = dmi.buildTimelineDmiModel(32, 32, 2, {
	{ name = "incompleta", data = "", fromFrame = 2, toFrame = 2 },
}, { 0.1, 0.1 })
assertEqual(gapModel, nil, "lacuna na timeline rejeitada")
assertEqual(gapError:find("sem tag", 1, true) ~= nil, true, "erro de lacuna acionável")


-- Nomes repetidos só são válidos como variantes distintas de movement.
local duplicate, duplicateError = dmi.buildTimelineDmiModel(1, 1, 2, {
	{ name = 'idle', data = '', fromFrame = 1, toFrame = 1 },
	{ name = 'idle', data = '', fromFrame = 2, toFrame = 2 },
}, { 0.1, 0.1 })
assertEqual(duplicate, nil, 'state duplicado recusado')
assertEqual(duplicateError:find('duplicado', 1, true) ~= nil, true, 'erro de duplicidade legível')
assert(dmi.buildTimelineDmiModel(1, 1, 2, {
	{ name = 'idle', data = '', fromFrame = 1, toFrame = 1 },
	{ name = 'idle', data = 'movement=1', fromFrame = 2, toFrame = 2 },
}, { 0.1, 0.1 }))
for _, duration in ipairs { 0, -1, math.huge, 0/0 } do
	local invalidDuration = dmi.buildTimelineDmiModel(1, 1, 1, {
		{ name = 'idle', data = '', fromFrame = 1, toFrame = 1 },
	}, { duration })
	assertEqual(invalidDuration, nil, 'duração inválida recusada')
end
for _, options in ipairs { 'dirs=2', 'dirs=8\nsources=S', 'rewind=talvez', 'loop=1.5', 'loop=1e999', 'dirs=1\nsources=xyz' } do
	assertEqual(dmi.parseDmiTagOptions { name = 'idle', data = options }, nil, 'opção inválida recusada: ' .. options)
end
local overlap = dmi.buildTimelineDmiModel(1, 1, 2, {
	{ name = 'a', fromFrame = 1, toFrame = 2 },
	{ name = 'b', fromFrame = 2, toFrame = 2 },
}, { 0.1, 0.1 })
assertEqual(overlap, nil, 'tags sobrepostas recusadas')
local specialName = 'espaço \\ "\n\t'
local specialDescription = assert(dmi.serializeDmiDescription { width = 1, height = 1, states = {
	{ name = '', dirs = 1, frames = 1 },
	{ name = specialName, dirs = 8, frames = 1 },
} })
local specialStates = dmi.parseStatesFromRawChunk(assert(dmi.makeDmiZtxtChunk(specialDescription)))
assertEqual(specialStates[1].name, '', 'nome vazio no chunk')
assertEqual(specialStates[2].name, specialName, 'nome especial no chunk')
print(string.format('OK — total de %d verificações', testsRun))
