-- Instale junto com Aseprite2DmiSheet.lua e atribua um atalho a este script.
local directory = app.fs.filePath(debug.getinfo(1, "S").source:sub(2))
local loader, err = loadfile(app.fs.joinPath(directory, "Aseprite2DmiSheet.lua"))
if not loader then return app.alert("Instale Aseprite2DmiSheet.lua na mesma pasta.\n" .. tostring(err)) end
loader("library").quickExportDmi()
