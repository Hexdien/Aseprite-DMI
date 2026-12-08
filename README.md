# AsepriteDmi - Aseprite Script

Export native BYOND DMI files directly from **Aseprite** tags and directional layers. No reference DMI or mapping is required after preparing the timeline.

---

## 🇺🇸 English

### 📖 About
AsepriteDmi is an Aseprite script that helps you organize and generate sprite sheets from your layered frames, or import frames from a sprite sheet into separate layers by direction.  
It is especially useful for character animations where frames are separated by direction (North, South, East, West).

### 🚀 Installation
1. Download `Aseprite2DmiSheet.lua` and `AsepriteExportDMI.lua`.
2. Place it inside your **Aseprite scripts folder**:
   - Windows: `C:\Users\<YourUser>\AppData\Roaming\Aseprite\scripts`
   - Linux: `~/.config/aseprite/scripts`
   - macOS: `~/Library/Application Support/Aseprite/scripts`
3. Restart Aseprite (or press **F5** to refresh scripts).  
4. Go to **File > Scripts > Aseprite2DmiSheet** to open the tool.

### 🕹️ How to Use
1. Prepare your project file using the **model file** provided in this repository.  
2. Organize your frames into layers or groups for each direction:
   - **Layer South** → Frames facing south  
   - **Layer North** → Frames facing north  
   - **Layer East** → Frames facing east  
   - **Layer West** → Frames facing west  
3. Run the script.  
4. In the initial dialog, choose either **Export** or **Import**:
   - **Export** → Generates a sprite sheet with frames positioned according to direction and columns.  
   - **Import** → Reads a sprite sheet and distributes frames into separate layers by direction.  
5. For Export, select the layers or groups for each direction and set the total number of columns for the sheet.  
6. AsepriteDmi will handle the layout automatically.

### 🏷️ Tag-based Export
Export can use Aseprite tags to mix regular 4-direction animations with 1-direction animations in the same sheet.

- Normal tags are exported as 4 directions: `South, North, East, West` for every frame.
- Add `[1]`, `[1dir]`, or `dirs=1` to a tag name to export that tag as 1 direction.
- For 1-direction tags, the source layer is `South` by default.
- To pick the source layer per frame, add an order after `[1:]`.

Example:

```text
walk                 -> 4 directions
meditate [1]         -> 1 direction, using South layer
spin kick [1:S,E,N,W] -> 1 direction, frames pulled from South, East, North, West layers
```

### ⚡ One-click DMI export

Install **both Lua files in the same scripts folder**. Open a saved `.aseprite`
with one tag per state and run **File > Scripts > AsepriteExportDMI**. You can
assign a keyboard shortcut to this script. It writes `YourSprite.dmi` beside
`YourSprite.aseprite`, replacing the previous export. It exports the current
in-memory artwork; save the master separately to keep your edits.

`South/North/East/West` layers or groups are detected automatically. For eight
directions, add `Southeast/Southwest/Northeast/Northwest`. Portuguese names and
abbreviations are also accepted. Each direction is rendered separately, even
when its group is hidden while editing. Inside it, hidden layers remain hidden;
blending, opacity, and visible edits are rendered by Aseprite. Background and
other layers outside the selected direction are excluded. Missing or ambiguous
directions produce an error instead of silently using another layer.

Use **Exportar DMI da Timeline** in the main script to choose other layers,
columns, or a destination. Older sheet export/import and mapping tools remain
in that menu.

Try `Model/Frames-DMI.aseprite`: its 75 frames / 26 tags are configured to match
all state names, order, directions, timing, movement, loop, and rewind options
in `Model/Base.dmi`. Export produces 276 tiles in a 544×544 PNG/DMI, with 13
transparent padding slots. Artwork comes from the Aseprite file, including its
visible edits; it differs from the body artwork in the reference DMI.
`Model/Frames.aseprite` is preserved as supplied.

### 📦 Native DMI Export from the Timeline

Use **Export DMI from Timeline** to generate a BYOND-readable `.dmi` directly,
without importing a base DMI first. Every timeline frame must belong to exactly
one tag; each tag becomes one DMI state.

The visible tag name is used as the state name by default. Add options to the
tag's User Data, one per line, when the DMI configuration differs:

```text
state=crashingleg
dirs=4
rewind=1
movement=1
loop=1
```

Recognized fields are:

- `state`: DMI state name; it can differ from the visible tag name.
- `dirs`: `1`, `4`, or `8`; the default is `4`.
- `sources`: source direction for each frame of a `dirs=1` state. The sequence
  repeats when it is shorter than the tag.
- `rewind`, `movement`: boolean options (`0/1`, `true/false`, `yes/no`).
- `loop`: non-negative integer.

Example using drawings from different directional groups for a directionless
animation:

```text
state=roundhouse-kick
dirs=1
sources=S,E,N,W
```

Eight-direction states use this native order: South, North, East, West,
Southeast, Southwest, Northeast, Northwest. Frame durations are read from the
Aseprite timeline and converted to DMI delay units automatically.

### ❤️ Support
If you want to support the project, you can donate here:  
- [PayPal](https://paypal.me/hexdien)  

---

## 🇧🇷 Português (Brasil)

### 📖 Sobre
O **AsepriteDmi** é um script para Aseprite que ajuda a organizar e gerar sprite sheets a partir de frames separados por direção (Norte, Sul, Leste, Oeste), ou importar frames de uma sprite sheet de volta para camadas separadas por direção.  
É ideal para animações de personagens em jogos.

### 🚀 Instalação
1. Baixe `Aseprite2DmiSheet.lua` e `AsepriteExportDMI.lua`.
2. Coloque-o na pasta de scripts do **Aseprite**:
   - Windows: `C:\Users\<SeuUsuario>\AppData\Roaming\Aseprite\scripts`
   - Linux: `~/.config/aseprite/scripts`
   - macOS: `~/Library/Application Support/Aseprite/scripts`
3. Reinicie o Aseprite (ou pressione **F5** para atualizar os scripts).  
4. Vá em **File > Scripts > Aseprite2DmiSheet** para abrir a ferramenta.

### 🕹️ Como Usar
1. Prepare seu arquivo utilizando o **modelo** disponível neste repositório.  
2. Organize seus frames em camadas ou grupos para cada direção:
   - **Layer Sul** → Frames voltados para o sul  
   - **Layer Norte** → Frames voltados para o norte  
   - **Layer Leste** → Frames voltados para o leste  
   - **Layer Oeste** → Frames voltados para o oeste  
3. Execute o script.  
4. No diálogo inicial, escolha **Exportar** ou **Importar**:
   - **Exportar** → Gera um sprite sheet com os frames posicionados de acordo com a direção e o número de colunas.  
   - **Importar** → Lê um sprite sheet e distribui os frames em camadas separadas por direção.  
5. Para Exportar, selecione as layers ou grupos correspondentes a cada direção e defina o número total de colunas da folha.  
6. O AsepriteDmi fará a organização automática dos frames.

### 🏷️ Exportação por Tags
O export pode usar tags do Aseprite para misturar animações normais de 4 direções com animações de 1 direção na mesma folha.

- Tags normais são exportadas como 4 direções: `Sul, Norte, Leste, Oeste` para cada frame.
- Adicione `[1]`, `[1dir]` ou `dirs=1` no nome da tag para exportar aquela tag como 1 direção.
- Em tags de 1 direção, a layer usada por padrão é `Sul`.
- Para escolher a layer usada em cada frame, coloque a ordem depois de `[1:]`.

Exemplo:

```text
andando                         -> 4 direções
meditar [1]                     -> 1 direção, usando a layer Sul
chute giratorio [1:S,L,N,O]     -> 1 direção, frames puxados das layers Sul, Leste, Norte, Oeste
```

### ⚡ Exportar DMI com um clique

Instale **os dois arquivos Lua na mesma pasta de scripts**. Abra um `.aseprite`
salvo, com uma tag por state, e execute **File > Scripts > AsepriteExportDMI**.
Você pode atribuir um atalho de teclado a esse script. Ele grava `SeuSprite.dmi`
ao lado de `SeuSprite.aseprite`, substituindo a exportação anterior. Usa os
desenhos atuais da memória; salve o mestre separadamente para guardar as edições.

As layers ou grupos `South/North/East/West` são reconhecidos automaticamente.
Para oito direções, adicione `Southeast/Southwest/Northeast/Northwest`. Nomes em
português e abreviações também funcionam. Cada direção é renderizada
separadamente, mesmo quando seu grupo está oculto durante a edição. Dentro do
grupo, layers ocultas continuam ocultas; opacidade, mesclagem e edições visíveis
são renderizadas pelo Aseprite. Background e layers fora da direção selecionada
não entram no DMI. Direções ausentes ou ambíguas geram um erro explicativo.

Use **Exportar DMI da Timeline**, no script principal, para escolher outras
layers, colunas ou destino. As ferramentas antigas de importação/exportação de
folha e mapeamento continuam no menu.

Para experimentar, abra `Model/Frames-DMI.aseprite`: os 75 frames / 26 tags já
estão configurados com os nomes, ordem, direções, tempos, movement, loop e rewind
do `Model/Base.dmi`. A exportação gera 276 tiles numa folha de 544×544, com 13
posições transparentes de preenchimento. Os desenhos são os do Aseprite,
incluindo as edições visíveis, e diferem do corpo do DMI de referência.
`Model/Frames.aseprite` permanece como foi fornecido.

### 📦 Exportação DMI Nativa pela Timeline

Use **Exportar DMI da Timeline** para gerar um `.dmi` reconhecido pelo BYOND sem
importar antes um DMI base. Todos os frames da timeline devem pertencer a uma
única tag; cada tag se torna um state do DMI.

Por padrão, o nome visível da tag vira o nome do state. Quando a configuração do
DMI for diferente, adicione as opções no User Data da tag, uma por linha:

```text
state=crashingleg
dirs=4
rewind=1
movement=1
loop=1
```

Campos reconhecidos:

- `state`: nome do state no DMI; pode ser diferente do nome visível da tag.
- `dirs`: `1`, `4` ou `8`; o padrão é `4`.
- `sources`: direção de origem de cada frame de um state com `dirs=1`. A ordem
  se repete quando for menor que o intervalo da tag.
- `rewind`, `movement`: opções booleanas (`0/1`, `true/false`, `sim/não`).
- `loop`: número inteiro não negativo.

Exemplo de animação sem direções usando desenhos de grupos diferentes:

```text
state=roundhouse-kick
dirs=1
sources=S,L,N,O
```

States de oito direções usam a ordem nativa: Sul, Norte, Leste, Oeste, Sudeste,
Sudoeste, Nordeste e Noroeste. As durações são lidas da timeline do Aseprite e
convertidas automaticamente para o `delay` do DMI.

### ❤️ Apoie o Projeto
Se você quiser apoiar o projeto, pode fazer uma doação:  
- [PayPal](https://paypal.me/hexdien)  

## Validação / Development

```sh
lua tests/test_dmi_format.lua
aseprite -b --script tests/test_aseprite_export.lua
aseprite -b Model/Frames-DMI.aseprite --script-param dmi-output=/tmp/Frames-DMI.dmi --script Aseprite2DmiSheet.lua
```

A suíte Lua valida formato, CRC, zlib, opções e timeline. A suíte no Aseprite
valida pixels e ordem de 1/4/8 direções, transparência, visibilidade, preservação
do mestre, erros antes da escrita e round-trip dos 26 states do modelo.

A preparação inicial do exemplo pode ser reproduzida com
`aseprite -b --script tools/prepare_model.lua`. Esse auxiliar lê o Base.dmi uma
única vez, configura tags e durações e grava **Frames-DMI.aseprite**, sem mudar o
original. As exportações seguintes usam somente o arquivo Aseprite preparado.

Referências de implementação: [API Image do Aseprite](https://aseprite.org/api/image),
[formato Aseprite](https://github.com/aseprite/aseprite/blob/main/docs/ase-file-specs.md)
e [referência BYOND](https://www.byond.com/docs/ref/info.html#/proc/icon).

Para repetir a checagem independente (Python + Pillow) e preparar o teste BYOND:

```sh
python3 tests/verify_dmi.py Model/Frames-DMI.dmi Model/Base.dmi --byond-fixture /tmp/dmi-native-validation
cd /tmp/dmi-native-validation
# Use os executáveis de console da sua instalação do BYOND:
# dm validate.dm        (Windows) / DreamMaker validate.dm (Linux)
# dd validate.dmb -trusted -close (Windows) / DreamDaemon validate.dmb -trusted -close (Linux)
```

O teste nativo compara a ordem dos nomes e extrai cada combinação de state,
movement, direção e frame, conferindo os 276 tiles pixel a pixel contra a folha.
Validado em Aseprite 1.3.18.6 e BYOND 516.1682 (via Wine). A interface gráfica dos
fluxos antigos de importação/mapeamento ainda precisa de uma revisão manual.
