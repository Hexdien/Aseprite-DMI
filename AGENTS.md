# Contexto do projeto para agentes

## Objetivo do projeto

Este repositório contém um script Lua para o Aseprite que trabalha com arquivos
`.dmi` da plataforma BYOND. Um DMI é um PNG cuja spritesheet é descrita por
metadados no chunk PNG `zTXt`, com a palavra-chave `Description`.

O script deve permitir editar no Aseprite e trocar dados com o BYOND sem perder
a organização dos `icon states`. Ele lê, organiza, salva e atualiza a folha e os
metadados para encaixá-los tanto no formato DMI quanto no arquivo `.aseprite`
usado pelo autor.

Converse em português com o autor. Consulte-o quando uma decisão de produto ou
uma convenção do arquivo mestre não puder ser inferida com segurança.

## Arquivos importantes

- `Aseprite2DmiSheet.lua`: implementação atual. É um monólito que reúne todos os
  diálogos, manipulação de imagens, leitura de PNG/DMI, inflate de zlib,
  interpretação de metadados e mapeamento entre states e tags.
- `README.md`: descrição pública, instalação e convenções atuais de exportação.
- `Como_usar.txt`: fluxo de uso em português.
- `Model/`: DMI e arquivo Aseprite usados como modelo.
- `Examples/`: imagens do fluxo atual.
- `TODO.md`: plano local das próximas tarefas. Ele é intencionalmente ignorado
  pelo Git. Leia-o no início da sessão quando estiver presente.

Não presuma que comentários que citam arquivos antigos como `SKILLS.md` ainda
representem arquivos versionados: alguns nomes históricos estão no `.gitignore`
ou já foram incorporados ao script principal.

## Estado atual confirmado no código

Há três fluxos relacionados, mas diferentes:

1. **Importação e exportação de uma folha BYOND**
   - A exportação monta uma nova spritesheet usando layers/grupos escolhidos para
     Sul, Norte, Leste e Oeste.
   - Com tags, o script exporta 4 direções por padrão e aceita 1 direção por meio
     de `[1]`, `[1dir]`, `dirs=1` ou uma ordem como `[1:S,L,N,O]` no nome ou no
     User Data da tag.
   - Esse fluxo gera a imagem na ordem esperada, mas não cria novos metadados DMI.

2. **Round-trip de um DMI existente**
   - `importDMI()` encontra e preserva o chunk `zTXt` bruto, além de descomprimir
     seu conteúdo em Lua puro para ler os states.
   - `exportDMI()` salva o sprite atual como PNG e reinsere exatamente o chunk
     preservado.
   - Portanto, a exportação atual depende de importar um DMI antes. Ela não gera
     metadados a partir da timeline e só é correta quando a nova folha continua
     compatível com os metadados antigos.

3. **Importação de states nas tags do arquivo mestre**
   - O usuário primeiro aprende um mapeamento usando o DMI base completo e as
     tags do `.aseprite` mestre na mesma ordem, com a mesma quantidade de frames.
   - Depois, `importDmiIntoTags()` usa a chave `(nome, frames, movement)` para
     colocar os tiles de outros DMIs nos intervalos das tags correspondentes.
   - Esse fluxo de importação está funcionando bem e deve permanecer compatível.

O parser atual guarda `name`, `dirs`, `frames`, `delay`, `loop`, `rewind` e
`movement`. A operação `Exportar DMI da Timeline` já coleta e valida tags, gera
uma folha de 1/4/8 direções, serializa a descrição DMI, escreve zlib e insere o
chunk `zTXt`. O fluxo foi validado em batch no Aseprite 1.3.18.6 e no BYOND 516.1682
(via Wine), incluindo leitura nativa e pixels dos 276 tiles do modelo. A exportação antiga de folha continua implementando 1 e 4
direções.

Arquivos locais gerados em tempo de execução incluem `dmi_metadata.bin`,
`dmi_mapping.lua` e `temp_dmi.png`. Tenha cuidado para não tratá-los como fonte
de verdade do projeto.

## Prioridade: exportar DMI diretamente da timeline

O próximo objetivo principal é abrir o arquivo `.aseprite` mestre e gerar um
`.dmi` nativo, pronto para o BYOND, sem importar um DMI de referência e sem
reutilizar seus metadados.

A timeline/tags do Aseprite deve fornecer, por state:

- nome do state;
- quantidade de frames;
- quantidade de direções: 1, 4 ou 8;
- duração/velocidade de cada frame, partindo dos tempos da timeline do Aseprite;
- indicador `rewind`;
- ordem do state na folha.

Também é necessário gerar as dimensões de cada tile e, se a compatibilidade do
projeto exigir, preservar opções como `movement`.

O resultado precisa combinar duas saídas produzidas a partir da mesma descrição
de states:

1. tiles da spritesheet na ordem nativa esperada pelo BYOND;
2. texto DMI `# BEGIN DMI ... # END DMI`, comprimido e inserido como um chunk
   `zTXt`/`Description` válido no PNG final.

Não basta renomear um PNG para `.dmi`. O chunk precisa ter comprimento,
compressão e CRC válidos, e os campos devem descrever exatamente a quantidade e
a ordem dos tiles gravados.

### Critérios mínimos de aceite

- Exportar diretamente de um `.aseprite`, em uma única operação, sem DMI base.
- O BYOND abrir o arquivo final nativamente e listar os states na ordem correta.
- Nomes, 1/4/8 direções, frames, delays diferentes por frame e `rewind` serem
  preservados.
- A contagem total descrita (`soma de dirs * frames`) corresponder à folha.
- O fluxo de importação e mapeamento atual continuar funcionando.
- Erros de configuração da timeline serem explicados antes de salvar um DMI
  inválido.

### Convenção aprovada para a timeline

- Cada frame pertence a exatamente uma tag e cada tag representa um state.
- O nome da tag é o nome padrão do state; `state=` no User Data o substitui.
- O User Data aceita `dirs`, `sources`, `rewind`, `movement` e `loop`.
- `dirs` aceita 1, 4 ou 8 e usa 4 quando omitido.
- `sources` escolhe a layer de cada frame apenas para states de uma direção.
- A ordem de oito direções é Sul, Norte, Leste, Oeste, Sudeste, Sudoeste,
  Nordeste e Noroeste.
- O `delay` é a duração do frame em segundos multiplicada por 10.
- Tags sobrepostas e intervalos sem tag são erros de validação.

O fixture atual `Model/Frames.aseprite` tem 75 frames e 26 tags, sem lacunas.
Seus nomes visuais e User Data ainda são os antigos. `Model/Frames-DMI.aseprite`
é uma cópia preparada com os nomes e opções do Base.dmi e o delay corrigido no
último frame de `throw`. A preparação é reproduzível por `tools/prepare_model.lua`;
o exportador não lê o Base.dmi. Os desenhos diferem da referência, o que o autor
explicitamente aceitou: exportar a composição das edições visíveis de cada direção.

`AsepriteExportDMI.lua` é o atalho de um clique e deve ser instalado junto do
script principal. Salva `<mestre>.dmi` ao lado do `.aseprite`, substituindo a
exportação anterior. A detecção automática exige direções não ambíguas. O renderer
usa uma cópia do sprite: ativa a direção e seus ancestrais, preserva visibilidade
interna, mesclagem e opacidade, e exclui Background/layers externas à direção.

## Direção de arquitetura

A divisão do monólito e a transformação em extensão do Aseprite são objetivos
futuros úteis, mas secundários à exportação nativa. Ao implementar a exportação,
prefira desde já separar responsabilidades em funções pequenas e testáveis:

- coletar e validar o modelo de states da timeline;
- montar a lista ordenada de tiles;
- serializar o texto dos metadados DMI;
- criar/inserir chunks PNG (`zTXt`, CRC e compressão);
- apresentar diálogos e acessar a API do Aseprite.

Uma refatoração ampla não deve ser misturada ao primeiro incremento funcional
sem necessidade. Preserve os fluxos existentes e extraia módulos gradualmente.

## Validação

As suítes disponíveis são `tests/test_dmi_format.lua` (Lua puro),
`tests/test_aseprite_export.lua` (Aseprite batch), `tests/verify_dmi.py` (CRC/zlib e
comparação independente) e `tests/validate_byond.dm` (motor nativo). Os comandos
estão no README. Para mudanças no formato:

- valide helpers puros com fixtures pequenas e resultados determinísticos;
- confira contagem e ordem de tiles contra os states serializados;
- reabra o DMI no próprio script e confira os metadados lidos;
- faça a validação final no BYOND/Dream Maker;
- teste pelo menos states de 1, 4 e 8 direções, um e vários frames, delays
  variados, nomes especiais e `rewind` ligado/desligado.
