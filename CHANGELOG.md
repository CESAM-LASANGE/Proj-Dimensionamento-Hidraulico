# Notas de versão

## 1.2.0 — OpenEsg, com a versão 1.1 do engenheiro integrada

Texto do release: [docs/NOTAS-v1.2.0.md](docs/NOTAS-v1.2.0.md).

O programa passa a se chamar **OpenEsg**. Esta versão junta a versão 1.1 feita pelo engenheiro (distribuída como `OpenEsg-1.1-Instalador.zip`) com o que veio na 0.3.0-alpha.1 (atualização automática, correção da lâmina e regras do traçado). Ela recebe o número 1.2.0 para ficar acima das duas. Onde as duas versões resolviam a mesma coisa, ficaram a interface e as regras do engenheiro. As decisões estão em `tests/DECISOES.md` (seção Fase 10).

### Nome, pasta de dados e atualização
- Executáveis e zips se chamam `OpenEsg` (`OpenEsg-1.2.0-windows-x86_64.zip`, `OpenEsg.exe`). Os zips trazem a pasta `Exemplo` (rede pronta em `.oesg` e o DXF) e o `Licencas.txt` (Godot e bibliotecas de terceiros).
- A pasta de dados passa a ser `%APPDATA%\OpenEsg` (Windows) ou `~/.local/share/OpenEsg` (Linux). Na primeira abertura, os dados da pasta do DimEsgoto são copiados para lá, sem substituir arquivos já existentes.
- Quem tem a 0.3.0-alpha.1 recebe a 1.2.0 pela atualização automática. Por isso, o manifesto continua com o nome `dimesgoto-atualizacao.json` e o mesmo formato. Só o User-Agent do atualizador passou a ser `OpenEsg/<versão>`.
- O programa abre com um projeto em branco. A rede de exemplo fica em Cálculos › Carregar rede de exemplo.

### Da versão 1.1 do engenheiro
- Perfis de cálculo da NBR 9649 (n = 0,013) e da NBR 14486 (PVC, n = 0,010), com a declividade mínima de cada norma. Trechos com situação Interceptor seguem a NBR 12207. O diâmetro é escolhido por busca contínua na tabela de tubos.
- Nos perfis de rugosidade antigos, uma declividade mínima construtiva configurada até 0,00455 m/m é usada como está; a falta de tensão trativa e a declividade abaixo da NBR viram advertências.
- O tipo do nó acompanha o degrau calculado: PV, PI ou TIL com degrau ou com tubo de queda (PV-D, TQ-PV, PI-D, PI-TQ, TIL-TQ). Numa rede toda de plástico, o PV sem degrau vira TIL (TR). TL não aceita vazão pontual. Um TIL de passagem com 2 entradas ou 2 saídas vira PV.
- Renumeração opcional no padrão 1-1, 1-2… ao dimensionar ("Renumerar nós, coletores e trechos ao dimensionar"). O coletor 1 é o caminho mais extenso, e o traçado inicial usa nomes provisórios T1, T2…
- Exportação da planta num único comando, Saídas › Exportar planta para DXF. Ele tem escolha de camadas, escala e padrão gráfico (SANCAD, CESG ou personalizado em TXT), e Saídas › Comparar padrões gráficos mostra os padrões lado a lado. Com o cálculo bloqueado, sai só o traçado. O comando "Exporta traçado para DXF" da 0.3.0-alpha.1 foi absorvido por este.
- Mapa temático, painel de camadas, impressão em escala, resumo executivo, interferências no perfil, Rede › Verificar rede e Rede › Editar seleção (propriedades em lote, unir trechos, inverter sentido, alinhar nós).
- Projeto salvo em `.oesg` (padrão), GeoPackage ou `.esg`. Topografia lida de DXF, GeoPackage ou Shapefile, e MDE em GeoTIFF para a cota dos PVs. Ao ler um DXF num projeto novo, os resultados vão para uma pasta `Resultados_<nome do DXF>` ao lado dele.
- Banco de custos com preços de referência SINAPI (10/2026, SP). Os preços SINAPI só preenchem tubos com preço zero, e nomes antigos de material passam a "PVC". A tabela de reduções saiu do banco e do orçamento.
- Depois de Ctrl+D, as observações ficam só na Planilha de observações, sem janela de alertas. O dimensionamento pode perguntar antes se o projeto ainda não foi salvo e se a rede é toda de plástico.
- Menus reorganizados (Arquivo, Exibir, Camadas, Rede, Cálculos, Saídas, Banco de dados, Ajuda), barras de ferramentas (Dividir, Deslocar e Perfil passaram para elas) e nova logo.

### Mantido da 0.3.0-alpha.1
- Lâmina conferida também com a vazão de início de plano (motor-4.2 = motor 4.1 do engenheiro + essa correção). Na 1.1 do engenheiro, o caso de 35 l/s no início e 20 l/s no fim saía em ø350 com o tubo cheio (y/D 1,00) e aprovado; aqui sai em ø400, com y/D 0,67 e 0,52.
- Atualização automática, conversão do TL ao receber 2 ou mais trechos, alerta de TL no meio da rede, extensão do trecho ao traçar, motivos do bloqueio da exportação e aviso de TIL de passagem acima de DN 300.

### Correções
- Projetos reabertos voltavam com `rug_iter_i` e `rug_iter_f` como número decimal, o que mudava a planilha de resultados (T5-02).
- Ligar um trecho num TIL de passagem que vira PV agora entra na lista de nós convertidos, como as outras conversões.
- A Ajuda indicava a pasta antiga do registro de erros.

### Testes
- Fase 10 (`tests/PHASE-10.md`): T10-01 a T10-12, cobrindo o nome e a abertura em branco, a migração dos dados do DimEsgoto, os formatos de projeto, os perfis NBR e o interceptor, os degraus e o tipo do nó, o TIL de passagem, o banco de custos, a exportação da planta pela janela, os menus, os módulos novos e a atualização automática.
- Fase 8: T8-06, T8-07, T8-09 e T8-10, que esperavam respostas do engenheiro, foram respondidos pela 1.1 e agora são testados.
- A referência do EVAL-002 foi refeita: os diâmetros não mudam, e o orçamento do exemplo passou de R$ 81.911,25 para R$ 336.274,94 com os preços SINAPI. Os testes que mudaram por causa da 1.1 estão justificados em `tests/DECISOES.md`, nenhum foi removido.

## 0.3.0-alpha.1 — versão de teste: conversão do TL, lâmina e atualização automática

Primeira versão de teste com os pedidos do engenheiro de 17/11/2026 (onda A da fase 8) e a primeira com atualização automática. Texto do release: [docs/NOTAS-v0.3.0-alpha.1.md](docs/NOTAS-v0.3.0-alpha.1.md).

### Atualização automática
- O programa instalado procura versão nova no GitHub ao abrir e pergunta antes de instalar. Ele baixa, confere a assinatura e o SHA-256 e troca o executável. A versão nova vale a partir da próxima abertura. Ajuda › Verificar atualizações… procura na hora, e Ajuda › Verificar atualizações ao abrir liga ou desliga a busca. Detalhes em [docs/ATUALIZACAO.md](docs/ATUALIZACAO.md).
- Quem está na 0.1.0 ou na 0.2.0 instala esta versão à mão uma última vez.
- Cada release passa a trazer `dimesgoto-atualizacao.json` e `.sig` (manifesto assinado), gerados pelo `tools/build_release.py`.

### Cálculo
- **Correção:** a lâmina máxima (75%, ou 50% acima da velocidade crítica) passa a ser conferida também com a vazão de início de plano quando ela é maior que a de fim. Antes, nesse caso, o programa podia aprovar um tubo trabalhando cheio. Projetos com vazão de início maior que a de fim podem ganhar diâmetros maiores ao serem dimensionados de novo. Os demais resultados não mudam (motor 3.2).

### Rede
- Ao ligar um trecho num TL de início de rede, o programa pergunta se ele passa a ser poço de visita (PV), poço de inspeção (PI) ou TIL de passagem.
- Um nó que passa a receber 2 ou 3 trechos vira PV automaticamente, sem mensagem. Projetos antigos com TL recebendo 2 ou mais trechos são corrigidos ao abrir. TL antigo recebendo um trecho aparece nos alertas ao dimensionar.
- Novo órgão acessório: TIL de passagem (sigla TIL-P), com símbolo próprio na planta e no DXF, no orçamento e com aviso acima de DN 300.
- A extensão do trecho aparece em vermelho junto a ele logo depois de traçar.
- A opção passou a se chamar "Numeração automática de PVs e trechos".

### Exportação
- Arquivos › Exporta traçado para DXF (sem resultados): o traçado pode ser exportado a qualquer momento, mesmo sem dimensionamento aprovado.
- O aviso de exportação bloqueada diz quais trechos impedem e por quê.

### Testes
- Fase 8 (`tests/PHASE-8.md`): T8-01 a T8-05 e T8-08 aprovados; T8-06, T8-07, T8-09 e T8-10 aguardam respostas do engenheiro.
- Fase 9 (`tests/PHASE-9.md`): atualização automática, T9-01 a T9-08, com um servidor HTTP local no runner. Há também o ensaio com os executáveis exportados (`tools/ensaio_atualizacao.py`).

## 0.2.0-alpha — edição segura da rede, traçado assistido e intercâmbio DXF/GeoPackage

Segunda versão para avaliação. Resumo para quem usa o programa: [docs/MUDANCAS-DESDE-0.1.0.md](docs/MUDANCAS-DESDE-0.1.0.md).

### Edição da rede
- Regras da rede no traçado: um afluente só pode ser ligado a um PV que já tenha saída, e cada PV recebe no máximo 3 trechos. Ligações fora dessas regras são recusadas com um aviso, e o PV fica destacado em vermelho ao passar o mouse sobre ele.
- Não é mais possível apagar o trecho de jusante de um PV que recebe dois ou mais trechos, nem o próprio PV, porque esses trechos ficariam sem saída. Um aviso explica o motivo.
- Apagar pede confirmação ("Deseja mesmo apagar o ponto…?"). Apagar um ponto intermediário une os dois trechos.
- Iniciar um coletor e finalizar ou cancelar sem traçar não deixa mais um nó solto. Apagar trechos também não deixa resíduos.
- Ferramenta de seleção por caixa (arrastar na área vazia), como nos programas de desenho: seleciona nós e trechos inteiramente dentro da caixa. Ctrl soma à seleção, Del apaga e Esc desfaz a seleção. Novo comando Trechos › Seleciona tudo.

### Planilhas
- Barra de exportação na vista de planilhas: aba atual em CSV, XLSX, HTML ou PDF, ou todas as planilhas numa pasta de trabalho XLSX (Arquivos › Exporta todas as planilhas).
- Colunas fixas ao rolar para a direita: Col., Trecho, PV e Ext. em Resultados (e as colunas de identificação nas demais). O XLSX exportado abre com as mesmas colunas congeladas.

### Intercâmbio
- Arquivos › Importa rede de DXF…: linhas e polilinhas dos layers escolhidos viram coletores (o sentido do desenho é o sentido do escoamento). Os segmentos inválidos são listados.
- Arquivos › Cadastro e SIG › Exporta rede (GeoPackage)…: arquivo .gpkg com as camadas de PVs e trechos (com os resultados, quando aprovados), pronto para o QGIS.

### Traçado assistido
- Durante o traçado, o raio de busca da interpolação aparece como um círculo no cursor, com as retas usadas e a cota que o próximo PV vai receber. Sobre uma curva de nível, o PV recebe a cota da curva, sem interpolação.
- Osnap (magnetismo, F10 ou botão OSNAP): o cursor gruda em PVs, pontos cotados, vértices de ruas, curvas de nível e ruas, com marcador e nome do alvo. Um PV colocado num ponto cotado recebe a cota do ponto.
- Orto (F9 ou botão ORTO): trechos e nós arrastados só na horizontal ou na vertical.

### Cálculo
- Alerta ao dimensionar para trechos isolados (sem deságue na rede principal) e para trechos com terreno sem caimento. É uma advertência: não bloqueia o cálculo e também aparece na Planilha de Observações.

### Testes
- 57 verificações automatizadas (eram 42). Novas fases 6 (T6-01 a T6-10, `tests/PHASE-6.md`) e 7 (T7-01 a T7-05, `tests/PHASE-7.md`).

## 0.1.0-alpha — primeira versão pública

Primeira versão para avaliação. Os resultados ainda precisam ser conferidos por um responsável técnico.

### Projeto da rede
- Área de trabalho gráfica estilo CAD: traçado de coletores com o mouse (de montante para jusante), zoom, pan, janela e grade de coordenadas N/E.
- Topografia por DXF (curvas de nível, ruas e pontos cotados, ASCII ou binário), com cálculo automático da cota dos nós pelas linhas de maior declive.
- Janelas de nó e de trecho; dividir, deslocar e apagar trechos; numeração automática de nós, trechos e coletores.
- Desfazer e refazer (Ctrl+Z / Ctrl+Y).

### Cálculo
- Dimensionamento conforme os critérios da NBR 9649: vazão mínima, tensão trativa, lâmina máxima (75% / 50%), velocidade crítica e velocidade máxima.
- Fórmula de Manning ou Universal, com ajuste de rugosidade pela velocidade.
- Degraus e tubos de queda, cotas intermediárias do terreno e escoramento automático.
- Validação de parâmetros, da estrutura da rede e do banco de custos antes do cálculo.

### Cadastro e SIG
- Ligações domiciliares em CSV, com relatório de importação.
- Bacias e sub-bacias em GeoJSON, com balanço de contribuições.
- Interferências em GeoJSON.
- Exportação e importação da rede em GeoJSON.

### Entregáveis
- Sete planilhas (trechos, nós, dimensionamento, quantitativos, resultados, orçamento e observações), exportáveis em CSV, XLSX, HTML e PDF.
- Memorial de cálculo em TXT ou PDF, com identificador de rastreabilidade.
- Planta e perfil em DXF, e perfil em PNG.
- Banco editável de materiais, tubos, PVs, pavimentos, escoramentos, reduções e acessórios.
- Resultados desatualizados ou não aprovados não são exportados como finais.

### Robustez
- Gravação atômica dos arquivos.
- Rejeição de arquivos corrompidos sem perder o projeto aberto.
- Registro de erros com rastreio, limitado a cerca de 10 MB.
- Detecção de encerramento inesperado.
- 42 verificações automatizadas (`python3 tests/run_tests.py`).

### Limitações conhecidas
- O executável do Windows ainda não é assinado nem tem ícone próprio no Explorer; o ícone aparece na janela.
- Impressão direta não existe: a planilha abre em HTML e a planta em PNG, e se imprime a partir deles.
- Os preços do banco são apenas referências.
- As curvas de ajuste de rugosidade foram lidas dos gráficos do manual do CEsg e são aproximadas.
