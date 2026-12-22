# OpenEsg

**Projeto e dimensionamento de redes coletoras de esgoto sanitário** — traçado gráfico sobre topografia, cálculo hidráulico pelos critérios da NBR 9649 (com perfis da NBR 14486 e da NBR 12207 para interceptores), planilhas, orçamento, perfis e exportação para CAD.

> ⚠️ **Versão 1.2.0.** Os resultados devem ser conferidos por um responsável técnico e validados contra a norma vigente e as exigências da concessionária antes de qualquer uso em projeto real.

![Planta com a rede de exemplo dimensionada](docs/planta.png)

## Download

Baixe a última versão na página de [**Releases**](../../releases):

| Sistema | Arquivo | Como abrir |
|---|---|---|
| Windows 10/11 (64 bits) | `OpenEsg-1.2.0-windows-x86_64.zip` | Extraia e abra `OpenEsg.exe` |
| Linux (64 bits) | `OpenEsg-1.2.0-linux-x86_64.zip` | Extraia e execute `./OpenEsg.x86_64` |

Não precisa instalar nada. No Windows, como o executável ainda não é assinado, o SmartScreen pode avisar "editor desconhecido": clique em **Mais informações › Executar assim mesmo**.

O programa abre com um projeto em branco. Para ver uma rede pronta, use **Cálculos › Carregar rede de exemplo**, ou abra o projeto da pasta `Exemplo` que vem no zip. Aperte **F1** para ver os comandos.

**Atualizações.** O programa avisa quando sai versão nova e se atualiza sozinho, sempre perguntando antes (Ajuda › Verificar atualizações…). Extraia o zip numa pasta onde você possa gravar, como Documentos ou Área de Trabalho. Quem usa o DimEsgoto 0.3.0-alpha.1 recebe a 1.2.0 pela atualização automática, e as configurações e o banco de custos passam para a pasta nova do OpenEsg. Quem está na 0.1.0 ou na 0.2.0 instala a 1.2.0 à mão uma última vez. Detalhes em [docs/ATUALIZACAO.md](docs/ATUALIZACAO.md).

## O que ele faz

**Traçado da rede**
- Área de trabalho estilo CAD. Botão direito inicia e termina um coletor, botão esquerdo cria os PVs, Shift continua o traçado e Ctrl marca trechos.
- Seleção por caixa (arrastar na área vazia) e exclusão com confirmação. As regras da rede são aplicadas na edição: um afluente só se liga a um PV com saída, cada PV aceita no máximo 3 entradas e nenhum trecho fica sem saída.
- Ao ligar um trecho num TL de início de rede, o programa pergunta se ele vira PV, poço de inspeção ou TIL de passagem; nó com 2 ou mais entradas vira PV sozinho. A extensão de cada trecho aparece em vermelho logo depois de traçar.
- **Rede › Verificar rede** aponta problemas da rede antes do cálculo. **Rede › Editar seleção** altera propriedades em lote, une dois trechos, inverte o sentido e alinha nós.
- Importação da rede a partir de DXF (linhas e polilinhas) ou GeoJSON.
- Osnap (F10) com magnetismo em PVs, pontos cotados, ruas e curvas; orto (F9); raio de busca da interpolação visível no cursor durante o traçado.
- Topografia em DXF, GeoPackage ou Shapefile (curvas de nível, ruas e pontos cotados), MDE em GeoTIFF para a cota dos PVs e camadas só de consulta, com cota automática dos nós.
- Painel de camadas com visibilidade e ordem; imagem de fundo, grade de coordenadas N/E, zoom, pan e janela.
- Mapa temático (Exibir › Mapa temático): colore a rede por situação hidráulica, diâmetro, material, declividade, profundidade, vazão, velocidade, lâmina ou tensão trativa.
- Desfazer e refazer (Ctrl+Z / Ctrl+Y).

**Dimensionamento**
- Vazões de início e fim de plano (população, consumo, coeficiente de retorno, K1, K2, infiltração e vazões pontuais).
- Fórmula de Manning ou Universal, com ajuste de rugosidade pela velocidade, ou os perfis da NBR 9649 (n = 0,013) e da NBR 14486 (PVC, n = 0,010).
- Trechos marcados como Interceptor usam os critérios da NBR 12207; os demais seguem os critérios gerais.
- Critérios: vazão mínima, tensão trativa, lâmina máxima (conferida nas vazões de início e de fim de plano), velocidade crítica e velocidade máxima, recobrimento e profundidade.
- Degraus, tubos de queda, cotas intermediárias do terreno e escoramento automático. O tipo do nó acompanha o degrau calculado: PV, poço de inspeção ou TIL com degrau ou com tubo de queda.
- Renumeração opcional no padrão 1-1, 1-2… ao dimensionar: o coletor 1 é o mais extenso e os afluentes vêm em seguida.
- Planilha de observações e resumo executivo. Advertências e erros impeditivos são tratados separadamente.

![Planilha de resultados](docs/resultados.png)

**Entregáveis**
- Planilhas de trechos, nós, dimensionamento, quantitativos, resultados, orçamento e observações, exportáveis em CSV, XLSX, HTML e PDF (a aba atual ou todas numa pasta XLSX), com as colunas de identificação fixas ao rolar.
- Memorial de cálculo (TXT/PDF) com identificador de rastreabilidade do resultado.
- Planta em DXF por um único comando (Saídas › Exportar planta para DXF), com escolha de camadas, escala e padrão gráfico (SANCAD, CESG ou personalizado). Se o cálculo estiver bloqueado, sai só o traçado. **Saídas › Comparar padrões gráficos** mostra os padrões lado a lado.
- Perfil longitudinal em DXF e PNG, com as interferências cruzadas.
- Impressão em escala.
- Banco editável de materiais, tubos, PVs, pavimentos, escoramentos e acessórios, com preços de referência SINAPI.

![Perfil longitudinal](docs/perfil.png)

**Cadastro e SIG**
- Ligações domiciliares em CSV, com relatório de importação (duplicadas, fora da área, sem consumo…).
- Bacias e sub-bacias em GeoJSON, com balanço de contribuições.
- Interferências em GeoJSON.
- Exportação e reimportação da rede em GeoJSON e exportação em GeoPackage (.gpkg).
- O projeto completo é salvo em `.oesg` (padrão), GeoPackage (`.gpkg`, com as camadas de PVs e trechos legíveis no QGIS) ou `.esg`.

## Rodar a partir do código-fonte

Requisitos: [Godot 4.4.1](https://godotengine.org/download/archive/4.4.1-stable/) e Python 3 (opcional, para o iniciador e os testes).

```bash
# abrir o app
python3 app/main.py            # ou: godot --path app

# abrir no editor do Godot
godot -e --path app
```

## Testes

Os casos de avaliação estão em [EVALS.md](EVALS.md), [tests/PHASE-2-5.md](tests/PHASE-2-5.md), [tests/PHASE-6.md](tests/PHASE-6.md), [tests/PHASE-7.md](tests/PHASE-7.md), [tests/PHASE-8.md](tests/PHASE-8.md), [tests/PHASE-9.md](tests/PHASE-9.md) e [tests/PHASE-10.md](tests/PHASE-10.md). O runner executa as fases em ordem e para na primeira que falhar:

```bash
python3 tests/run_tests.py                 # todas as fases (abre uma janela por alguns segundos nos testes visuais)
python3 tests/run_tests.py --sem-grafico   # só modo headless
python3 tests/run_tests.py --fase 1        # uma fase
```

O relatório sai em `tests/report/`. As decisões técnicas adotadas estão em [tests/DECISOES.md](tests/DECISOES.md).

## Gerar os executáveis

Com os [modelos de exportação do Godot 4.4.1](https://github.com/godotengine/godot/releases/tag/4.4.1-stable) instalados:

```bash
python3 tools/build_release.py        # gera dist/v<versão>/: zips de Windows e Linux, SHA256SUMS.txt e o manifesto assinado da atualização
python3 tools/ensaio_atualizacao.py   # ensaio: o executável exportado se atualiza sozinho a partir de um servidor local
```

A assinatura usa a chave privada de `~/.config/dimesgoto/chave-atualizacao.pem`, que fica fora do repositório. O passo a passo da publicação está em [docs/ATUALIZACAO.md](docs/ATUALIZACAO.md).

## Estrutura

```
app/        projeto Godot (GDScript)
  main.gd         janela principal, menus, planilhas, arquivos
  plan_view.gd    área de trabalho (traçado)
  calc.gd         motor de cálculo, quantitativos e orçamento
  net.gd          rede: nós, trechos, coletores, numeração
  topo.gd, dxf.gd topografia e DXF
  cadastro.gd     ligações, bacias e balanço
  geo.gd          GeoJSON
  gpkg.gd         GeoPackage (SQLite escrito sem bibliotecas)
  sqlite_leitor.gd, vetor.gd, raster.gd   leitura de GeoPackage, Shapefile e GeoTIFF
  report.gd       memorial, CSV/XLSX/HTML/PDF, DXF
  exportacao_planta.gd, planta_dxf.gd, dxf_padroes.gd, dxf_posicoes.gd   exportação da planta em DXF
  previa_grafica.gd, comparador.gd       prévia e comparação dos padrões gráficos
  impressao_escala.gd   impressão em escala
  mapa_tematico.gd      mapa temático
  verificar_rede.gd, editar_rede.gd      verificação e edição em lote da rede
  interferencias_perfil.gd               interferências no perfil
  marcador_orgao.gd, marcador_trecho.gd  símbolos de nós e trechos
  db.gd           banco de itens de custo
  registro.gd     registro de erros
  atualizador.gd  atualização automática
exemplos/   rede de exemplo (projeto .oesg e DXF)
tests/      suíte de avaliação (fixtures, referências, runner)
tools/      build, assinatura e ensaio da atualização
versoes/    versão anterior (tabela de trechos), preservada
docs/       imagens do README
```

## Dados do usuário e registro de erros

Configurações, banco de custos e registros ficam em:
- Windows: `%APPDATA%\OpenEsg`
- Linux: `~/.local/share/OpenEsg`

Na primeira abertura, o OpenEsg copia para lá os dados da pasta antiga do DimEsgoto (`…/godot/app_userdata/DimEsgoto`), se ela existir.

Se algo der errado, abra **Ajuda › Registro de erros…**, use **Salvar relatório…** e anexe o arquivo a uma [issue](../../issues).

## Origem

O OpenEsg (antes chamado DimEsgoto) é desenvolvido pelo CESAM-UEMS. Foi inspirado nas funcionalidades descritas no manual do usuário do **CEsg** (FCTH), um programa clássico de projeto de redes de esgoto, e no plugin QEsg do QGIS. É um projeto independente, escrito do zero: não usa código do CEsg e não tem vínculo com a FCTH nem com a Tigre. Os nomes de materiais do banco de dados padrão são apenas exemplos editáveis.

## Licença

A definir.
