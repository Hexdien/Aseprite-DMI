world
    fps = 10
    New()
        ..()
        var/list/expected = json_decode(file2text("expected.json"))
        var/list/actual = icon_states('export.dmi')
        var/list/names = expected["all_states"]
        if(actual.len != names.len)
            world.log << "FAIL state count"
            shutdown()
            return
        for(var/i = 1; i <= names.len; i++)
            if(actual[i] != names[i])
                world.log << "FAIL state order at [i]"
                shutdown()
                return
        var/count = 0
        for(var/list/tile in expected["tiles"])
            var/icon/image = icon('export.dmi', tile["state"], tile["dir"], tile["frame"], tile["movement"])
            if(image.Width() != 32 || image.Height() != 32)
                world.log << "FAIL tile dimensions"
                shutdown()
                return
            var/signature = ""
            for(var/y = 32; y >= 1; y--)
                for(var/x = 1; x <= 32; x++)
                    var/pixel = lowertext(image.GetPixel(x,y))
                    if(length(pixel) == 7) pixel += "ff"
                    signature += "[pixel];"
            if(md5(signature) != tile["hash"])
                world.log << "FAIL tile [count + 1]: [json_encode(tile)]"
                shutdown()
                return
            count++
        world.log << "PASS: native BYOND read all states and [count] tiles with identical RGBA pixels"
        text2file("PASS [count] tiles", "result.txt")
        shutdown()
